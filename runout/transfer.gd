extends Resource
# Offline-baked transfer hall, no scene rebuilding during a run.
@export var version:int=1
@export var cells:Array=[]
@export var bounds:Array=[]
@export var labels:Array=[]
@export var cues:Array=[]
@export var totals:Dictionary={}

@export var ground_mask:Image
