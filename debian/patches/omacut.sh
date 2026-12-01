# The test suite uses Qt 6.9+ APIs (QDragEnterEvent from a QPointF); it is not installed,
# so leave it out of the default build.
f=$(echo omacut-*/CMakeLists.txt)
expect "$f" 'add_executable(omacut_tests '
sed -i 's/add_executable(omacut_tests /add_executable(omacut_tests EXCLUDE_FROM_ALL /' "$f"
