# PictureSwipe toolchain test

Throwaway Flutter app. It checks whether an iOS app built without a Mac can use the
photo library the way PictureSwipe needs: import a picture with its bytes and date
intact, create a folder and an album, file the picture, and delete it.

The GitHub Actions workflow builds an unsigned `.ipa` on a macOS runner. The file is
then signed with a free Apple ID and installed from Linux with a sideloading tool.

The app adds one test picture (dated 2020-02-29) and removes it again in step 4.
