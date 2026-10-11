extends Resource
class_name Level

@export var number: int
@export var packageNumber: int = 1
@export var order: int
@export var waves: Array

## List with all the content numbers
@export var contentList: Array[int]
## List contaning all the difficulty levels the current level uses inside each content
@export var contentDifficultyList: Array[Array]
