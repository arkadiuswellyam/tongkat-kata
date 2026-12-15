class_name TrailDrawer
extends Node2D
## A dedicated drawing layer that sits above the background sprite but
## below cards/actors. Its owner paints magic trails through the
## `painter` callable (called with this node as the CanvasItem to draw on).
## Needed because a parent node's _draw() runs *before* its children's,
## so trails drawn by the screen itself would hide under the background.

var painter: Callable


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
