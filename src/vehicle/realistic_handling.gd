class_name RealisticHandling
extends HandlingModel
## Grounded handling: the shared tyre/suspension simulation acts without hidden help.
## Optional assists (ABS, traction control) are switched in the tuning data.


func mode_name() -> String:
	return "Realistic"
