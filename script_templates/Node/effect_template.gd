# meta-name: Effect
# meta-description: Create an effect which can be applied to a target.
extends Effect

var member_var := 0

func execute(targets: Array[Node], _delay: float = 0.0) -> void:
	print("Mon effet à pour cible : %s" % targets)
	print("Ca a fait %s chose" % member_var)
