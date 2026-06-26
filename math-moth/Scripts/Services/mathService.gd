extends Node

var questions01: Array[String] = [
	"V",
	"II",
	"IV",
	"X",
	"C",
	"XX",
	"I + II",
	"V - I",
	"IX",
	"VIII",
	"XVI",
	"XXXII",
	"M",
	"VI",
	"I",
	"D",
	"CC"
]

var questions02: Array[String] = [
	"√4",
	"√1",
	"√9",
	"√16",
	"√25",
	"√100",
	"√36",
	"√49",
	"√64",
	"√81",
	"√144",
	"√121",
	"√4 + √1",
	"√25 - √9",
	"√100 * √16"
]

func returnRandomQuestion(content: int) -> String:
	if content == 1:
		var questionIndex = randi_range(1, len(questions01) - 1)
		return questions01[questionIndex]
	if content == 2:
		var questionIndex = randi_range(1, len(questions02) - 1)
		return questions02[questionIndex]
	return ""
