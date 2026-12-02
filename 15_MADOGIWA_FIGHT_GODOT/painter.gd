extends Node2D
## 描画を外から差し込む Node2D（各画面の draw_world / draw_hud を呼ぶ）。

var paint := Callable()


func _draw() -> void:
	if paint.is_valid():
		paint.call(self)
