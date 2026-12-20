# meta-name: Effect
# meta-description: Create an effect which can be applied to a target.
class_name MonSuperEffet
extends Effect

var member_var := 0

func execute(targets: Array[Node]) -> void:
	print("Mon effet à pour cible : %s" % targets)
	print("Ca a fait %s chose" % member_var)
