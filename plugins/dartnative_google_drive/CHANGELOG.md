## 1.1.0

- `gather` and `gatherFilesFromFolder` take `everyCopy: true`, which
  lists every copy when Drive holds several folders or files of one
  name, also those no path reaches.
- `downloadById` and `deleteById` reach one file or folder by its id,
  such as one of those copies.
- Every file a listing or an upload gives carries the id of its folder
  as `parentId`.
- `uploadById` puts new content in a file given by its id, which keeps
  its id, name and folder.
- `uploadToFolder` puts a file into a folder given by its id, over the
  file of that name there or as a new one.
- `folderIn` gives the id of a folder inside a folder given by its id,
  and makes it when it is not there.
- `GoogleDriveRoot.folderId` gives the id of each root, the starting
  point for working by ids.
- Several uploads that start together into a new folder no longer leave
  an empty second folder of that name in Drive, as 1.0.0 could, though
  no file was lost or hidden.

## 1.0.0

- First release: on iOS and Android, list, upload, download, delete, move
  and rename files in the user's Google Drive, in the app's hidden folder
  or among the files the app made in My Drive, and follow the progress of
  a transfer.
