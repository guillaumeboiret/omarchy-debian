import QtQuick
import QtQuick.Effects

// Debian port: QtQuick.Effects has RectangularShadow only since Qt 6.9, and
// Debian 13 has 6.8, where every surface that uses SurfaceShadow would fail to
// load. This has the same properties, drawn with MultiEffect's blur. Being a
// file beside its user, it gives way to Qt's own once that exists.
Item {
  id: root
  property real radius: 0
  property color color: "black"
  property real blur: 10
  property real spread: 0
  property vector2d offset: Qt.vector2d(0, 0)

  Item {
    id: plain
    readonly property real pad: Math.ceil(root.blur) + 1
    x: root.offset.x - root.spread - pad
    y: root.offset.y - root.spread - pad
    width: Math.max(0, root.width + root.spread * 2) + pad * 2
    height: Math.max(0, root.height + root.spread * 2) + pad * 2
    visible: root.blur <= 0

    Rectangle {
      anchors.fill: parent
      anchors.margins: plain.pad
      radius: Math.max(0, root.radius + root.spread)
      color: root.color
    }
  }

  MultiEffect {
    visible: root.blur > 0
    anchors.fill: plain
    source: plain
    autoPaddingEnabled: false
    blurEnabled: true
    blurMax: Math.max(2, Math.ceil(root.blur))
    blur: 1
  }
}
