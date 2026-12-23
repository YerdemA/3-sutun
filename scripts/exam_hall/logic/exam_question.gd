class_name ExamQuestion
extends RefCounted

## Numbers printed on the paper. The answer is the next number in the row.
var terms: Array[int] = []
var answer: int = 0
## Options printed under the row, in paper order. Includes the answer.
var choices: Array[int] = []
## False once ink and tears have taken the question. It has no accepted answer.
var solvable: bool = true
var solved: bool = false


func _init(row: Array[int], next: int) -> void:
	terms = row
	answer = next


func key() -> String:
	return str(terms)
