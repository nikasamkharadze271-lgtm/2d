from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_CELL_VERTICAL_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.section import WD_SECTION

OUT = r"C:\Users\PC\Documents\2d\Color_Chase_Beginner_Development_Guide.docx"

doc = Document()
sec = doc.sections[0]
sec.top_margin = Inches(.7); sec.bottom_margin = Inches(.7)
sec.left_margin = Inches(.78); sec.right_margin = Inches(.78)

styles = doc.styles
styles['Normal'].font.name = 'Aptos'; styles['Normal'].font.size = Pt(10.5)
styles['Normal'].paragraph_format.space_after = Pt(6)
for name, size in [('Title', 28), ('Heading 1', 18), ('Heading 2', 14), ('Heading 3', 11)]:
    s=styles[name]; s.font.name='Aptos Display'; s.font.size=Pt(size); s.font.bold=True; s.font.color.rgb=RGBColor(0,0,0)
    s.paragraph_format.space_before=Pt(13 if name!='Title' else 0); s.paragraph_format.space_after=Pt(6)
code_style=styles.add_style('Code Block', WD_STYLE_TYPE.PARAGRAPH)
code_style.font.name='Consolas'; code_style.font.size=Pt(8.2)
code_style.paragraph_format.space_after=Pt(5); code_style.paragraph_format.left_indent=Inches(.16)

def shade(cell, color):
    tcPr=cell._tc.get_or_add_tcPr(); shd=OxmlElement('w:shd'); shd.set(qn('w:fill'),color); tcPr.append(shd)
def cell_text(cell, text, bold=False, color=None):
    p=cell.paragraphs[0]; p.paragraph_format.space_after=Pt(3); p.paragraph_format.space_before=Pt(3)
    r=p.add_run(text); r.bold=bold; r.font.size=Pt(9)
    if color: r.font.color.rgb=RGBColor(*color)
    cell.vertical_alignment=WD_CELL_VERTICAL_ALIGNMENT.CENTER
def table(headers, rows, widths=None):
    t=doc.add_table(rows=1, cols=len(headers)); t.alignment=WD_TABLE_ALIGNMENT.CENTER; t.style='Table Grid'
    for i,h in enumerate(headers): shade(t.rows[0].cells[i],'183A5A'); cell_text(t.rows[0].cells[i],h,True,(255,255,255))
    for ri,row in enumerate(rows):
        cells=t.add_row().cells
        for i,val in enumerate(row):
            if ri%2: shade(cells[i],'EEF4F8')
            cell_text(cells[i],str(val))
    if widths:
        for row in t.rows:
            for i,w in enumerate(widths): row.cells[i].width=Inches(w)
    doc.add_paragraph()
    return t
def p(text='', boldlead=None):
    par=doc.add_paragraph()
    if boldlead and text.startswith(boldlead):
        par.add_run(boldlead).bold=True; par.add_run(text[len(boldlead):])
    else: par.add_run(text)
    return par
def bullets(items):
    for x in items: doc.add_paragraph(x, style='List Bullet')
def numbered(items):
    for x in items: doc.add_paragraph(x, style='List Number')
def code(text):
    for line in text.strip('\n').split('\n'):
        par=doc.add_paragraph(style='Code Block'); par.add_run(line)
def h(text, level=1): doc.add_heading(text, level=level)
def page(): pass

# cover
title=doc.add_paragraph(style='Title'); title.alignment=WD_ALIGN_PARAGRAPH.CENTER; title.add_run('Color Chase Game Development Guide')
sub=doc.add_paragraph(); sub.alignment=WD_ALIGN_PARAGRAPH.CENTER; sub.add_run('A beginner proof step by step guide to making a 2D color survival game in Godot').italic=True
doc.add_paragraph()
p('This editable guide takes you from an empty folder to a playable mobile friendly Color Chase prototype. It is written for a first time game maker. Build one milestone at a time, test it, and only then continue.')
p('Engine recommendation: Godot 4.6. This is a recommendation, not a previous decision. The guide uses Godot 4.6 names and menus because it is free, capable for 2D games, and exports to Android.')
h('How to use this guide',1)
numbered(['Read the confirmed decisions first so you know what must not change.', 'Create exactly the folders and node names shown.', 'Paste each script into the named file without mixing scripts together.', 'Run the milestone test before moving forward.', 'When something fails, use the troubleshooting section instead of guessing.'])
h('Confirmed decisions from prior discussion',1)
table(['Area','Confirmed decision'],[
('Game type','A 2D color based survival game.'),('Color loop','The player color changes every 5 seconds.'),('Collision rule','Matching color enemies are absorbed. A different color enemy kills the player.'),('Movement','The player has a dash with a 2 second cooldown.'),('Combat','No weapons or projectiles. Enemies attack by biting.'),('World','A dark but evenly lit sci fi spaceship or futuristic room.'),('Characters','Colorful, non glowing, anime inspired characters.'),('Boss','A sci fi boss is wanted.'),('Art sizing','Pixel art sizing was discussed, including 128 by 128 sprites.'),('Budget','Prefer free assets; paid assets must cost at most 10 dollars.'),('Scope','Keep the game simple to build while preserving an addictive survival loop.')])
h('New recommendations used in this guide',1)
p('Everything below is a recommendation unless it is repeated in the confirmed table: 1280 by 720 landscape viewport; 32 pixel collision bodies; 5 basic enemy colors; a score based difficulty ramp; a three phase boss; and touch controls. Change any recommendation later if playtesting says it is not fun.')
page()

h('Contents',1)
table(['Part','What you will complete'],[
('1','Install Godot and create the project'),('2','Create folders and import art safely'),('3','Build the arena and player'),('4','Add the color timer and matching rule'),('5','Add enemies and biting collision'),('6','Add dash and HUD'),('7','Add enemy variety and a boss'),('8','Add audio, mobile controls, and balancing'),('9','Optimize, export Android, publish, and troubleshoot')])
h('Part 1 Install and create the project',1)
p('Download Godot from godotengine.org. Choose Godot 4.6 stable for your operating system. Godot is portable on Windows: unzip it, then run the Godot executable. Do not use the .NET edition for this beginner guide.')
numbered(['On the Project Manager screen click Create.', 'Name the project Color Chase.', 'Choose an empty folder you can find later, for example Documents/ColorChase.', 'Choose Compatibility renderer for the widest Android support. Click Create and Edit.', 'At the top choose Project, Project Settings, Display, Window. Set Viewport Width to 1280 and Height to 720. Set Stretch Mode to canvas_items and Stretch Aspect to expand.', 'Choose Project, Project Settings, Input Map. Add actions named move_left, move_right, move_up, move_down, dash, and skill. Bind WASD and arrow keys to movement, Space to dash, and E to skill.'])
h('Milestone test 1',2); p('Press F6. Godot may ask you to choose a main scene because none exists. That is expected. Close the run window and continue.')
h('Part 2 Folder structure',1)
p('In the FileSystem panel, right click res://, choose Create New, then Folder. Create the following folders. Keep scripts separate from scenes and art so you can find errors later.')
table(['Folder','Purpose'],[('scenes','Saved Godot scenes such as Main and Player'),('scripts','GDScript files'),('art/player','Player sprites'),('art/enemies','Enemy sprites'),('art/environment','Floor and wall art'),('art/ui','Icons and buttons'),('audio/music','Looping music'),('audio/sfx','Short sound effects')])
h('Art rules',2)
bullets(['A 128 by 128 character sprite is large enough for a readable player in a 1280 by 720 game. If it looks too large, display it at 64 by 64 or 96 by 96; the source file can still be 128 by 128.', 'For pixel art, select a texture in FileSystem, open Import, turn Filter off, then click Reimport. This keeps pixels sharp.', 'Use colorful flat colors and clean silhouettes. Avoid emission/glow materials on characters to respect the confirmed art direction.', 'Before downloading any asset, read its license. Use free CC0, public-domain, or explicitly commercial-use assets. For paid assets, keep each purchase at or below 10 dollars.'])
page()

h('Part 3 Create the arena scene',1)
numbered(['Click Scene, New Scene. Choose Other Node. Search for Node2D and click Create.', 'Rename it Main. Press Ctrl+S and save it as scenes/Main.tscn.', 'Add a child Node2D named Arena. Later it will draw the floor.', 'Add a child Node2D named Enemies. This keeps spawned enemies organized.', 'Add a child CanvasLayer named HUD. UI inside a CanvasLayer stays fixed while the camera moves.', 'Open Project, Project Settings, Application, Run and choose scenes/Main.tscn as Main Scene.'])
p('For a first prototype, use Godot drawing instead of waiting for a floor image. Create scripts/arena.gd, attach it to Arena, and paste this complete script.')
code('''extends Node2D

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color("101826"))
    for x in range(0, 1281, 64):
        draw_line(Vector2(x, 0), Vector2(x, 720), Color("1c2b3d"), 1.0)
    for y in range(0, 721, 64):
        draw_line(Vector2(0, y), Vector2(1280, y), Color("1c2b3d"), 1.0)
    draw_rect(Rect2(20, 20, 1240, 680), Color("5a718a"), false, 4.0)''')
p('Click Arena, click Attach Script, select scripts/arena.gd, and replace the generated text. The room will be dark but readable; later you can replace it with spaceship art.')
h('Part 4 Create the player scene',1)
numbered(['Click Scene, New Scene, Other Node, and choose CharacterBody2D. Rename it Player.', 'Add child CollisionShape2D. In Inspector beside Shape click empty, choose New RectangleShape2D, then set Size to 32, 32.', 'Add child Polygon2D. In Inspector beside Polygon, click Create Points and make a simple diamond or square. This is temporary art.', 'Save as scenes/Player.tscn.', 'In Main, drag Player.tscn from FileSystem into the scene tree. Set its Position to 640, 360.'])
p('Create scripts/player.gd, attach it to the Player root, and paste this complete script.')
code('''extends CharacterBody2D

signal color_changed(color_name: String, color: Color)
signal died(reason: String)
signal absorbed

@export var move_speed := 240.0
@export var dash_speed := 650.0
@export var dash_duration := 0.16
@export var dash_cooldown := 2.0
@export var color_duration := 5.0

const COLORS = [
    {"name": "Red", "value": Color("e84d5b")},
    {"name": "Blue", "value": Color("4f9dff")},
    {"name": "Yellow", "value": Color("f4ce55")},
    {"name": "Green", "value": Color("55c77a")},
    {"name": "Purple", "value": Color("af74e8")}
]

var current_index := 0
var current_name := "Red"
var current_color := Color("e84d5b")
var color_timer := 0.0
var dash_timer := 0.0
var dash_cooldown_left := 0.0
var dash_direction := Vector2.RIGHT
var alive := true

func _ready() -> void:
    _set_color(0)

func _physics_process(delta: float) -> void:
    if not alive:
        velocity = Vector2.ZERO
        return
    color_timer += delta
    if color_timer >= color_duration:
        color_timer = 0.0
        _set_color((current_index + 1) % COLORS.size())
    dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta)
    var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
    if input != Vector2.ZERO:
        dash_direction = input.normalized()
    if Input.is_action_just_pressed("dash") and dash_cooldown_left <= 0.0:
        dash_timer = dash_duration
        dash_cooldown_left = dash_cooldown
    if dash_timer > 0.0:
        dash_timer -= delta
        velocity = dash_direction * dash_speed
    else:
        velocity = input * move_speed
    move_and_slide()
    position.x = clampf(position.x, 36, 1244)
    position.y = clampf(position.y, 36, 684)

func _set_color(index: int) -> void:
    current_index = index
    current_name = COLORS[index]["name"]
    current_color = COLORS[index]["value"]
    $Polygon2D.color = current_color
    color_changed.emit(current_name, current_color)

func time_left() -> float:
    return color_duration - color_timer

func hit_enemy(enemy_name: String, enemy_color: Color) -> void:
    if not alive: return
    if enemy_color == current_color:
        absorbed.emit()
    else:
        alive = false
        died.emit("A " + enemy_name + " bit you while you were " + current_name + ".")''')
page()

h('Milestone test 2',1)
p('Press F6, select Main if asked, and press F5. The player should move with WASD or arrow keys, change color every five seconds, and dash with Space. If movement does not work, recheck Input Map spelling exactly.')
h('Part 5 Create the enemy',1)
numbered(['Create a new Area2D scene and rename it Enemy.', 'Add CollisionShape2D. Create a new CircleShape2D and set Radius to 18.', 'Add Polygon2D and draw a simple triangle with the Polygon tool.', 'Save it as scenes/Enemy.tscn.', 'Create scripts/enemy.gd, attach it to Enemy, and paste the script below.'])
code('''extends Area2D

@export var speed := 92.0
var color_name := "Red"
var enemy_color := Color("e84d5b")
var target: Node2D

func setup(new_name: String, new_color: Color, new_target: Node2D) -> void:
    color_name = new_name
    enemy_color = new_color
    target = new_target
    $Polygon2D.color = enemy_color

func _ready() -> void:
    body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
    if target:
        global_position += global_position.direction_to(target.global_position) * speed * delta

func _on_body_entered(body: Node2D) -> void:
    if body.has_method("hit_enemy"):
        body.hit_enemy(color_name, enemy_color)
        queue_free()''')
h('Add spawning to Main',2)
p('Attach a new script to Main named scripts/main.gd. This is the complete first version; it spawns enemies from the edge and handles score and game over.')
code('''extends Node2D

@export var enemy_scene: PackedScene
@onready var player = $Player
@onready var enemies = $Enemies
var spawn_timer := 0.0
var spawn_every := 1.2
var score := 0

func _ready() -> void:
    player.absorbed.connect(_on_absorbed)
    player.died.connect(_on_died)

func _process(delta: float) -> void:
    if not player.alive: return
    spawn_timer += delta
    if spawn_timer >= spawn_every:
        spawn_timer = 0.0
        _spawn_enemy()

func _spawn_enemy() -> void:
    var enemy = enemy_scene.instantiate()
    enemies.add_child(enemy)
    var side = randi() % 4
    if side == 0: enemy.position = Vector2(randf_range(0,1280), -25)
    elif side == 1: enemy.position = Vector2(1305, randf_range(0,720))
    elif side == 2: enemy.position = Vector2(randf_range(0,1280), 745)
    else: enemy.position = Vector2(-25, randf_range(0,720))
    var choice = player.COLORS[randi() % player.COLORS.size()]
    enemy.setup(choice["name"], choice["value"], player)

func _on_absorbed() -> void:
    score += 1
    spawn_every = maxf(0.42, 1.2 - score * 0.015)

func _on_died(reason: String) -> void:
    print("Game over: ", reason, " Score: ", score)''')
p('Select Main. In Inspector drag Enemy.tscn into the Enemy Scene export field. This assignment is essential; without it Godot cannot spawn an enemy.')
page()

h('Milestone test 3',1)
bullets(['Run the game. Enemies should enter from every side and chase the player.', 'When an enemy color equals the player color, touching it removes the enemy and increments score.', 'When colors differ, touching it ends the run. This confirms the confirmed core rule is working.', 'If all enemies are invisible, make sure each Polygon2D has at least three points.'])
h('Part 6 HUD and feedback',1)
p('The prototype needs clear information but not clutter. New recommendation: show the current color, the seconds left, score, and a dash ring. Put these in the CanvasLayer so they do not move with the arena.')
numbered(['Select HUD, add a Control child named UI.', 'Set Layout to Full Rect using the Layout menu.', 'Add a Label named ColorLabel at the top left. Add labels named TimerLabel and ScoreLabel below it.', 'Attach scripts/hud.gd to UI and use the code below.', 'Drag the Player and UI nodes into the HUD script fields in Inspector, or replace the paths if your nodes have different names.'])
code('''extends Control
@export var player: Node
@export var game: Node
@onready var color_label = $ColorLabel
@onready var timer_label = $TimerLabel
@onready var score_label = $ScoreLabel

func _process(_delta: float) -> void:
    if player:
        color_label.text = "COLOR: " + player.current_name
        color_label.modulate = player.current_color
        timer_label.text = "CHANGE: %.1f" % player.time_left()
        score_label.text = "ABSORBED: %d" % game.score''')
p('Recommended audio: add AudioStreamPlayer children to Main for music and to Player for dash, absorb, and death sounds. In Inspector assign OGG or WAV files. Connect Player signals to small functions that call play() on the correct AudioStreamPlayer.')
h('Part 7 Enemy types and boss',1)
p('These are recommendations, not earlier confirmed decisions. Add one new enemy type only after the basic enemy feels reliable.')
table(['Enemy','Recommended behavior','Why it is readable'],[('Chaser','The basic enemy; walks directly at the player.','Teaches the color rule.'),('Fast biter','Moves 1.6 times faster but has a smaller collision body.','Creates dash decisions.'),('Drifter','Moves slowly until close, then bites quickly.','Creates tension without projectiles.'),('Swarm','Three weak chasers spawn together.','Tests spatial awareness.'),('Boss','Large sci fi creature that alternates color and uses bite charges.','A milestone without breaking the no projectile rule.')])
p('Boss recommendation: give the boss a visible 1 second wind up before a charge. Its current color should be obvious. If the player matches it, the player earns a safe absorb window; otherwise the player must dash away. Never make the boss attack unavoidable.')
page()

h('Part 8 Boss build plan',1)
numbered(['Duplicate Enemy.tscn and rename the root Boss. Increase the CollisionShape2D radius to 60.', 'Attach a Boss.gd script. Reuse the same color matching and biting rules as Enemy.', 'Add a Timer child named ChargeTimer. Set Wait Time to 3.0 and One Shot off.', 'On timeout, stop moving for one second, then charge toward the player for 0.7 seconds.', 'Add a boss health or survival timer only after the charge is fun. A beginner friendly choice is survive 30 seconds rather than combat damage.'])
h('Part 9 Mobile controls',1)
p('For touch devices, add two TextureButton or Button nodes inside HUD. Name them DashButton and SkillButton. Use a large minimum size, at least 96 by 96 physical pixels. Put movement on the left and action buttons on the lower right. Do not place critical controls beside a screen edge.')
bullets(['For a virtual stick, use a Control with gui_input and calculate a direction from its center to the touch point. Pass that vector into Player through a set_virtual_move method.', 'For DashButton, connect pressed to player.dash_requested = true. The Player script still owns the cooldown.', 'Test on a real phone early. Mouse input can hide accidental overlaps or tiny buttons.', 'Give buttons an opaque outline and a simple symbol; do not rely on color alone for accessibility.'])
h('Part 10 Difficulty and balancing',1)
table(['Value','Starter value','Change when'],[('Color duration','5 seconds confirmed','Only change after several playtests.'),('Dash cooldown','2 seconds confirmed','Keep this fixed at first.'),('Player speed','240','Increase if the room feels cramped.'),('Enemy speed','92','Lower it if new players die before one color change.'),('Spawn every','1.2 seconds','Reduce gradually toward 0.42 as score increases.'),('Boss survival','30 seconds recommended','Use 20 seconds for a first demo.')])
p('Playtest question set: Can a new player explain why they died? Can they see their current color? Does dash save them from danger but not solve every problem? Do rooms remain readable when many colors are on screen? Record answers after every three playtests.')
h('Part 11 Optimization',1)
bullets(['Use one texture atlas or one sprite sheet per character type when possible.', 'Reuse enemy scenes; do not load files every time an enemy spawns.', 'Cap active enemies on mobile, for example 25 to 40 depending on art complexity.', 'Prefer circles and rectangles for collision shapes. Avoid many detailed polygon collisions.', 'Use OGG for music and short WAV or OGG sounds for effects.', 'Test with the Android device connected before adding expensive particles or screen shaders.'])
page()

h('Part 12 Android export and publishing',1)
numbered(['Install Android Studio and the Android SDK. In Godot open Editor, Editor Settings, Export, Android and set the SDK path and debug keystore path.', 'Open Project, Export. Click Add and choose Android.', 'For a first test, leave debug enabled and click Export Project or Export Project Manager to create an APK.', 'Copy the APK to an Android phone or use one click deploy with USB debugging enabled.', 'For release, create a keystore, enter a unique package name such as com.yourname.colorchase, set version code to 1, and export an AAB for Google Play.', 'Before publishing, prepare icon, feature graphic, privacy policy if you collect data, store description, screenshots, age rating, and test track build.'])
p('Google Play policies change regularly. Before release, verify current requirements directly in Play Console and Google Play policy documentation. Do not assume a past tutorial is still current.')
h('Troubleshooting',1)
table(['Problem','Likely cause','Fix'],[('Player does not move','Input Map names differ from script.','Open Project Settings, Input Map. Match every name exactly.'),('Enemy does not spawn','Enemy Scene export field is empty.','Select Main and drag Enemy.tscn into the field.'),('Enemy ignores player','setup was not called or target is null.','Put a print(target) inside Enemy.setup and rerun.'),('Matching enemy kills player','Colors are not identical Color values.','Use the same player.COLORS dictionary for both player and enemies.'),('Pixel art is blurry','Texture filtering is on.','Select image, Import, disable Filter, Reimport.'),('Dash repeats forever','Cooldown timer is not decreasing.','Keep dash_cooldown_left = maxf(0.0, dash_cooldown_left - delta) in _physics_process.'),('Android build fails','SDK or JDK path is wrong.','Reopen Editor Settings Export Android and correct paths.'),('Game is too hard','Spawns are too fast or colors are unclear.','Slow spawning, enlarge labels, and give a short color-change grace period.')])
h('Final checklist',1)
bullets(['The player changes color every five seconds.', 'Matching enemies are absorbed; different colors kill immediately.', 'Dash has a two second cooldown.', 'No weapons or projectiles exist in the player or enemy design.', 'Enemies communicate biting through animation, sound, or a clear wind up.', 'The room is dark but evenly lit and characters stay colorful without glow.', 'All art licenses meet the free or 10 dollar maximum preference.', 'Every scene runs without red errors in the Output panel.', 'Touch controls work on a real Android device.', 'At least five people playtest the game before release.'])
p('You now have a deliberately small, testable Color Chase foundation. Add polish only after the confirmed core loop is instantly understandable and fun.')

# footer
for s in doc.sections:
    fp=s.footer.paragraphs[0]; fp.alignment=WD_ALIGN_PARAGRAPH.CENTER
    fp.add_run('Color Chase Beginner Development Guide')

doc.core_properties.title='Color Chase Game Development Guide'
doc.core_properties.subject='Beginner guide for building Color Chase in Godot'
doc.save(OUT)
print(OUT)
