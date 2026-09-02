extends Control

@onready var progressBar: ProgressBar = $MainPanel/ProgressBarGroup/ProgressBar

func updateProgress(progress: float) -> void:
	progressBar.value = progress
