extends Resource
# Static campus compressed by bake.gd. Each cell already contains GPU-ready
# row-major instance matrices, linear pigments and surface codes. Runtime only
# binds the resources to this room's environment; there is no generator tick.
@export var version:int=1
@export var cells:Array=[]
@export var fixtures:Array=[]
@export var bounds:Array=[]
@export var lettering:Array=[]
@export var cues:Array=[]
@export var totals:Dictionary={}

