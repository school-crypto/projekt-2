require 'ruby2d'

# --- Window settings ---
height = 1080
width = 1920
set fullscreen: false
set fps_cap: 30
close_bind = 'k'      # key to force-quit the program
run_bind = 'return'   # key to run script.rb

set height: height
set width: width

# --- Timing ---
@tick = 0             # increments every frame in the update loop
@tick_rate = 30       # frames per second (used to convert ticks to seconds)

# --- Crop settings ---
@plant_times = {}     # stores the tick each field was planted, used to track grow time
@grow_time = 150      # ticks until a planted crop is ready to harvest (5 seconds)
@cooldown = 90        # (reserved for future use)
@wait_time = 10       # default ticks to wait between scripted actions

@score = 0            # increments on each harvest attempt

Dir.chdir("C:/programmering/tillämpad_prog/_slutprojekt_farmer")

# --- Field states ---
# Each field can be in one of these states:
# "empty"         → freshly plowed, ready to water
# "needs_planting" → watered, ready to plant
# "harvestable"   → planted, growing or ready to harvest
# "needs plowing" → harvested, must be plowed before reuse
# "grassy"        → left empty too long, must be plowed before reuse

# --- Colors mapped to each state ---
weed = Color.new('#8ba189')
@empty         = 'green'
@harvestable   = weed
@needs_planting = 'aqua'
@needs_plowing = 'brown'
@grass         = 'olive'

@field_states = {}    # maps each field Square object → its current state string

# --- Field creation ---
# Creates a square field at (x, y), registers it in @field_states as "empty"
def create_field(x, y)
  field = Square.new(x: x, y: y, size: 250, color: @empty, z: 1)
  @field_states[field] = "empty"
  field
end

# 4x4 grid of fields (column x row layout)
@field_1s  = create_field(460, 10)
@field_2s  = create_field(730, 10)
@field_3s  = create_field(1000, 10)
@field_4s  = create_field(1270, 10)

@field_5s  = create_field(460, 280)
@field_6s  = create_field(730, 280)
@field_7s  = create_field(1000, 280)
@field_8s  = create_field(1270, 280)

@field_9s  = create_field(460, 550)
@field_10s = create_field(730, 550)
@field_11s = create_field(1000, 550)
@field_12s = create_field(1270, 550)

@field_13s = create_field(460, 820)
@field_14s = create_field(730, 820)
@field_15s = create_field(1000, 820)
@field_16s = create_field(1270, 820)

# --- Drone (player) ---
@drone = Image.new(
  "C:/programmering/tillämpad_prog/_slutprojekt_farmer/img/drone.png",
  x: (@field_1s.x + 50),   # start centered over field_1
  y: (@field_1s.y + 50),
  width: 150,
  height: 150,
  z: 5                      # render above fields
)

# --- Movement boundary [x_min, x_max, y_min, y_max] ---
# Prevents the drone from moving outside the field grid
@border = [
  @field_1s.x,
  @field_4s.x + @field_4s.size,
  @field_1s.y,
  @field_13s.y + @field_13s.size
]

# --- 2D position grid ---
# @pos[row][column] gives the field Square at that grid position
@row1 = [@field_1s,  @field_2s,  @field_3s,  @field_4s]
@row2 = [@field_5s,  @field_6s,  @field_7s,  @field_8s]
@row3 = [@field_9s,  @field_10s, @field_11s, @field_12s]
@row4 = [@field_13s, @field_14s, @field_15s, @field_16s]

@pos = [@row1, @row2, @row3, @row4]

# --- Drone grid position tracking ---
@row = 0
@column = 0
@current_pos = @pos[@row][@column]   # the field the drone is currently over

# --- Grass timers ---
# Maps each field → the tick it became "empty" (after plowing)
# 0 means the field hasn't been plowed yet this session
@grass_timer = @pos.flatten.each_with_object({}) { |field, h| h[field] = 0 }
@grass_grow_time = 90   # ticks until an empty field becomes grassy (3 seconds)

# --- Movement ---
# Each method moves the drone one step if within bounds,
# updates @current_pos, then waits @wait_time ticks (for scripted use)

def up()
  if @drone.y - 270 >= @border[2]
    @drone.y -= 270
    @row -= 1
  else
    puts "You can not move outside the border"
  end
  @current_pos = @pos[@row][@column]
  wait(@wait_time)
end

def down()
  if @drone.y + 270 <= @border[3] - 150
    @drone.y += 270
    @row += 1
  else
    puts "You can not move outside the border"
  end
  @current_pos = @pos[@row][@column]
  wait(@wait_time)
end

def left()
  if @drone.x - 270 >= @border[0]
    @drone.x -= 270
    @column -= 1
  else
    puts "You can not move outside the border"
  end
  @current_pos = @pos[@row][@column]
  wait(@wait_time)
end

def right()
  if @drone.x + 270 <= @border[1] - 150
    @drone.x += 270
    @column += 1
  else
    puts "You can not move outside the border"
  end
  @current_pos = @pos[@row][@column]
  wait(@wait_time)
end

# Teleports drone back to field_1, resets grid position tracking
def reset()
  @drone.x = @field_1s.x + 50
  @drone.y = @field_1s.y + 50
  @row = 0
  @column = 0
  @current_pos = @pos[@row][@column]
end

# --- Farming actions ---
# Each requires the field to be in a specific state to succeed

# Waters the current field: empty → needs_planting
def water()
  if @field_states[@current_pos] == "empty"
    @current_pos.color = @needs_planting
    @field_states[@current_pos] = "needs_planting"
    puts "Field watered, needs planting"
  else
    puts "Can't plant on this field (state: #{@field_states[@current_pos]})(must be: empty)"
  end
  wait(@wait_time)
end

# Plants the current field: needs_planting → harvestable
# Records the tick so grow time can be tracked
def plant()
  if @field_states[@current_pos] == "needs_planting"
    @current_pos.color = @harvestable
    @field_states[@current_pos] = "harvestable"
    @plant_times[@current_pos] = @tick
    puts "Field planted, ready to harvest in #{@grow_time / @tick_rate} seconds"
  else
    puts "Can't plant on this field (state: #{@field_states[@current_pos]}) (must be: needs_planting)"
  end
  wait(@wait_time)
end

# Harvests the current field if the crop has fully grown: harvestable → needs plowing
# Increments score on every harvest attempt (hit or miss on timing)
def harvest()
  if @field_states[@current_pos] == "harvestable"
    if @tick >= @plant_times[@current_pos] + @grow_time
      @current_pos.color = @needs_plowing
      @field_states[@current_pos] = "needs plowing"
      puts "Field harvested, ready to plow"
    else
      ticks_left = (@plant_times[@current_pos] + @grow_time) - @tick
      puts "Crop still growing! #{ticks_left / @tick_rate} seconds left"
    end
    @score += 1
  else
    puts "Can't harvest on this field (state: #{@field_states[@current_pos]}) (must be: harvestable)"
  end
  wait(@wait_time)
end

# Plows the current field: needs plowing OR grassy → empty
# Starts the grass countdown timer for that field
def plow()
  state = @field_states[@current_pos]
  if state == "needs plowing" || state == "grassy"
    @current_pos.color = @empty
    @field_states[@current_pos] = "empty"
    @grass_timer[@current_pos] = @tick
    puts "Field plowed, ready to water"
  else
    puts "Can't plow on this field (state: #{state}) (must be: needs plowing or grassy)"
  end
  wait(@wait_time)
end

# --- Grass growth ---
# Called every tick. Checks all fields — if a field has been empty
# for >= @grass_grow_time ticks since plowing, it turns grassy
def grass_check()
  @grass_timer.each do |field, start_tick|
    if @field_states[field] == "empty" && start_tick > 0
      if @tick - start_tick >= @grass_grow_time
        field.color = @grass
        @field_states[field] = "grassy"
      end
    end
  end
end

# --- Script execution / Fiber wait system ---
# wait() pauses a running script fiber for a given number of ticks.
# If called from a manual keypress (outside a fiber), it does nothing.
def wait(ticks)
  if Fiber.current == @script_fiber
    @wait_until = @tick + ticks
    Fiber.yield   # pause here; update loop will resume when @wait_until is reached
  end
end

# Reads and runs script.rb inside a Fiber so wait() can pause it mid-execution
def run_script()
  code = File.read("script.rb")
  @script_fiber = Fiber.new { eval(code) }
  @script_fiber.resume
rescue => e
  puts "Script error: #{e.message}"
end

# --- Key bindings ---

on :key_down do |event|
  run_script() if event.key == run_bind   # run script.rb
end

on :key_down do |event|
  Process.kill("KILL", Process.pid) if event.key == close_bind   # force quit
end

on :key_down do |event|
  down()    if event.key == 's'
  up()      if event.key == 'w'
  left()    if event.key == 'a'
  right()   if event.key == 'd'
  reset()   if event.key == 'r'
  water()   if event.key == 'p'
  plant()   if event.key == 'o'
  harvest() if event.key == 'l'
  plow()    if event.key == 'm'
end

# --- Main loop ---
update do
  @tick += 1

  grass_check()   # check if any empty fields should turn grassy

  # resume the script fiber once the wait period has elapsed
  if @script_fiber&.alive? && @tick >= (@wait_until || 0)
    @script_fiber.resume
  end
end

show

# record: 3.437