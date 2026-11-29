extends "res://scripts/characters/character_sprite_animator.gd"
class_name HeroineWorldSprite

@export_enum("yuna", "akira", "reina") var heroine_id := "yuna"

func _ready() -> void:
	super._ready()
	var atlas_path := "res://assets/characters/spritesheets/processed/%s.png" % heroine_id
	configure(atlas_path, 3, false)
