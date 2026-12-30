import QtQuick
import Quickshell

// Debian port: compiles each file in OMARCHY_CHECK_QML (one path a line) without
// creating anything, so an update that needs a newer Qt or Quickshell than Debian
// has is refused before it replaces the desktop. Run by debian/check-shell.
ShellRoot {
  Component.onCompleted: {
    var files = String(Quickshell.env("OMARCHY_CHECK_QML")).split("\n").filter(function(f) { return f !== "" })
    var bad = 0
    for (var i = 0; i < files.length; i++) {
      var component = Qt.createComponent("file://" + files[i])
      if (component.status === Component.Ready) continue
      bad++
      console.log("CHECK-BAD " + files[i] + ": " + component.errorString().trim().split("\n").pop())
    }
    console.log("CHECK-DONE " + files.length + " " + bad)
  }
}
