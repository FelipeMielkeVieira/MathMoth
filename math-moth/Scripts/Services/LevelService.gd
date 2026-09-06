extends Node
class_name LevelService

var levels: Dictionary[int, Dictionary] = {
	1: {
		"order": 1,
		"waves": [
			{
				"order": 1,
				"interval": 0,
				"enemies": ["Spider"]
			},
			{
				"order": 2,
				"interval": 6,
				"enemies": ["Spider", "Spider"]
			}
		]
	}
}
