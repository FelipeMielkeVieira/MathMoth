extends Resource
class_name LevelSave

## Number of the level the current User is in
@export var currentLevelNumber: int = 1

## Indicates whether the player has completed the initial tutorial
@export var tutorialCompleted: bool = false

## Indicates whether the story introduction has already been shown
@export var storyIntroductionSeen: bool = false

## Package numbers whose introductory book has already been shown
@export var introducedPackageNumbers: Array[int] = []

## Book page introductions already shown
@export var introducedBookPageKeys: Array[String] = []

