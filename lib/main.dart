// Throwaway app: checks that a Flutter build installed without a Mac can do
// everything PictureSwipe needs from the iOS photo library.
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';

const folderName = 'PictureSwipe Test';
const albumName = 'Toolchain';

void main() => runApp(const MaterialApp(home: TestPage()));

class TestPage extends StatefulWidget {
  const TestPage({super.key});

  @override
  State<TestPage> createState() => _TestPageState();
}

class _TestPageState extends State<TestPage> {
  final _log = <String>[];
  bool _busy = false;
  AssetEntity? _asset;
  AssetPathEntity? _folder;
  AssetPathEntity? _album;

  void _say(String line) => setState(() => _log.add(line));

  Future<void> _step(String name, Future<String> Function() body) async {
    setState(() => _busy = true);
    try {
      _say('OK    $name: ${await body()}');
    } catch (e) {
      _say('FAIL  $name: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<String> _permission() async {
    final state = await PhotoManager.requestPermissionExtend();
    if (state != PermissionState.authorized) {
      throw 'state is ${state.name}; the test needs full access';
    }
    return 'full access, ${await PhotoManager.getAssetCount()} assets in the library';
  }

  Future<String> _importAndHash() async {
    final data = await rootBundle.load('assets/test.jpg');
    final bytes = data.buffer.asUint8List();
    final created = DateTime(2020, 2, 29, 12);
    final asset = await PhotoManager.editor.saveImage(
      bytes,
      filename: 'pictureswipe-test.jpg',
      creationDate: created,
    );
    _asset = asset;
    final back = await asset.originBytes;
    if (back == null) throw 'imported, but the original bytes are not readable';
    final same = sha256.convert(bytes) == sha256.convert(back);
    return 'imported ${bytes.length} bytes, read back ${back.length}, '
        'bytes identical: $same, date kept: ${asset.createDateTime == created} '
        '(${asset.createDateTime})';
  }

  Future<String> _folderAndAlbum() async {
    final asset = _asset;
    if (asset == null) throw 'run step 2 first';
    final folder = await PhotoManager.editor.darwin.createFolder(folderName);
    if (folder == null) throw 'folder was not created';
    final album = await PhotoManager.editor.darwin.createAlbum(albumName, parent: folder);
    if (album == null) throw 'album was not created';
    _folder = folder;
    _album = album;
    await PhotoManager.editor.copyAssetToPath(asset: asset, pathEntity: album);
    final count = await album.assetCountAsync;
    return 'folder "$folderName" with album "$albumName", album now holds $count asset(s)';
  }

  Future<String> _delete() async {
    final asset = _asset;
    if (asset == null) throw 'run step 2 first';
    final deleted = await PhotoManager.editor.deleteWithIds([asset.id]);
    if (deleted.isEmpty) throw 'nothing deleted (dialog declined?)';
    _asset = null;
    final album = _album;
    final folder = _folder;
    if (album != null) await PhotoManager.editor.darwin.deletePath(album);
    if (folder != null) await PhotoManager.editor.darwin.deletePath(folder);
    return 'test picture deleted, test album and folder removed';
  }

  @override
  Widget build(BuildContext context) {
    final steps = <(String, Future<String> Function())>[
      ('1  Permission and count', _permission),
      ('2  Import test picture, compare bytes', _importAndHash),
      ('3  Create folder and album, file the picture', _folderAndAlbum),
      ('4  Delete the test picture and clean up', _delete),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('PictureSwipe toolchain test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (name, body) in steps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: _busy ? null : () => _step(name, body),
                child: Text(name),
              ),
            ),
          const SizedBox(height: 8),
          SelectableText(
            _log.isEmpty ? 'Run the steps in order.' : _log.join('\n\n'),
            style: const TextStyle(fontFamily: 'Menlo', fontSize: 13),
          ),
        ],
      ),
    );
  }
}
