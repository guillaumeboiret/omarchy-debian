# Qt 6.8: QDir::mkpath(path, permissions) is 6.9+; create, then set the permissions.
f=$(echo folio-*/src/fileops.cpp)
expect "$f" 'mkpath(trash + "/files", owner)'
perl -pi -e 's/QDir\(\)\.mkpath\(([^,()]+), owner\)/(QDir().mkpath($1) \&\& QFile::setPermissions($1, owner))/g' "$f"
# The test suite uses Qt 6.9+ APIs and is not installed. bin/build doesn't pass -DBUILD_TESTING=OFF,
# so make OFF the default.
f=$(echo folio-*/CMakeLists.txt)
expect "$f" 'option(BUILD_TESTING "Build the tests" ON)'
sed -i 's/option(BUILD_TESTING "Build the tests" ON)/option(BUILD_TESTING "Build the tests" OFF)/' "$f"
# Qt 6.8: Flickable has no acceptedButtons (6.9+); without it a drag on empty space scrolls.
for q in folio-*/src/FolderGrid.qml folio-*/src/FileListView.qml; do
  expect "$q" '^    acceptedButtons: Qt.NoButton'
  sed -i '/^    acceptedButtons: Qt.NoButton/d' "$q"
done
q=$(echo folio-*/src/FolderColumns.qml)
expect "$q" 'clip: true'
perl -0pi -e 's/(    Flickable \{\n        id: flick\n(?:.*\n){0,3}?)        acceptedButtons: Qt\.NoButton\n/$1/' "$q"
