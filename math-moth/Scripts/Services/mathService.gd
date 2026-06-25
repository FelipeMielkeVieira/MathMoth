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
]

func returnRandomQuestion(content: int) -> String:
	if content == 1:
		var questionIndex = randi_range(1, len(questions01))
		return questions01[questionIndex]
	return ""
