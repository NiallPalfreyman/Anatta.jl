#==============================================================================#
# Anatta.jl - Ani's learner-facing session and laboratory interface
# The core deliberately uses no external scientific-computing packages.
#==============================================================================#
module Anatta

#==============================================================================#
# Preamble
#==============================================================================#
include("Session.jl")
include("Ani.jl")

#==============================================================================#
# Public interface
#==============================================================================#
export Activity, act, act!, ani, askme, demo, go, hint, home, home!
export lab, lab!, reply, setup, answer

#------------------------------------------------------------------------------#
"The current learner session, initially unregistered."
const session = Session()
const guide = Ani()

#==============================================================================#
# Implementation: learner identity and persistent progress
#==============================================================================#
"Locate the installed repository, rather than relying on the working folder."
repository() = normpath( joinpath( @__DIR__, ".."))

#------------------------------------------------------------------------------#
"Use one simple, filesystem-safe learner identifier."
function learner_key( name::String)
	key = strip( name)
	isempty( key) && throw(ArgumentError( "Learner name cannot be empty"))
	occursin( r"^[\p{L}\p{N} _-]+$", key) ||
		throw(ArgumentError( "Use letters, digits, spaces, _ or -"))

	key
end

#------------------------------------------------------------------------------#
"The progress file is outside the installed package."
registry_file( s::Session) = joinpath( s.anatta_config, s.learner * ".lnr")

#------------------------------------------------------------------------------#
"Write progress atomically so interruption does not leave half a record."
function save()
	s = session
	mkpath(s.anatta_config)
	path = registry_file( s)
	temporary = tempname( s.anatta_config)

	try
		open( temporary, "w") do io
			println( io, s.lab_num)
			println( io, s.current_act)
			println( io, s.home_dir)
		end
		mv(temporary, path; force=true)
	finally
		isfile( temporary) && rm( temporary)
	end

	nothing
end

#------------------------------------------------------------------------------#
"Restore an existing record or start at the first available lab."
function restore!( s::Session)
	path = registry_file(s)

	if isfile( path)
		lines = readlines( path)
		length( lines) == 3 || error("Invalid learner registry: $path")
		s.lab_num = parse( Int, lines[1])
		s.current_act = parse(Int, lines[2])
		s.home_dir = lines[3]
	else
		s.lab_num = first_lab()
		s.current_act = 1
		s.home_dir = joinpath(homedir(), "Anatta", s.learner)
	end
	s.lab_num >= 0 && s.current_act >= 1 ||
		error("Invalid lab or Activity number in learner registry")
	mkpath( s.home_dir)

	nothing
end

#------------------------------------------------------------------------------#
"Find the first available numbered lab without assuming Lab000 exists."
function first_lab()
	folder = joinpath(repository(), "Labs")
	isdir( folder) || error("Anatta Labs directory is missing: $folder")
	numbers = Int[]

	for name in readdir( folder)
		match_result = match(r"^Lab(\d+)\.jl$", name)
		isnothing( match_result) ||
			push!( numbers, parse( Int, match_result.captures[1]))
	end
	isempty( numbers) && error("No numbered labs found in $folder")

	minimum( numbers)
end

#------------------------------------------------------------------------------#
"Set up paths and restore one learner's saved position."
function install!( s::Session, learner::String)
	s.anatta_home = repository()
	s.anatta_config = joinpath( DEPOT_PATH[1], "Anatta")
	s.learner = learner_key( learner)

	mkpath( s.anatta_config)
	restore!( s)

	nothing
end

#==============================================================================#
# Implementation: loading laboratories and preparing resources
#==============================================================================#
"Find the Activity vector supplied by a lab without altering the old one."
function read_lab( number::Int)
	path = labfile( repository(), number)
	isfile(path) || throw( ArgumentError( "Lab not found: $path"))

	# Opening a fresh module prevents old lab definitions leaking into a new lab.
	workspace = Module(gensym(:AnattaLab))
	Core.eval( workspace, :(using Base))
	Core.eval( workspace, :(const Activity = $Activity))
	Core.eval( workspace, :(const session = $session))
	items = Base.include( workspace, path)
	items isa AbstractVector{Activity} ||
		error("Lab activities must be a vector of Activity objects")
	isempty(items) && error("Lab contains no Activities: $path")

	collect(Activity, items)
end

#------------------------------------------------------------------------------#
"Switch labs only after the new lab has loaded successfully."
function lab!( number::Int=session.lab_num, activity::Int=1)
	items = read_lab( number)
	1 <= activity <= length( items) + 1 ||
		throw(BoundsError( items, activity))

	session.lab_num = number
	session.current_act = activity
	session.activities = items
	focus!( guide, number, activity)
	save()

	askme()
end

#------------------------------------------------------------------------------#
"Make the next or selected Activity current and save that choice."
function act!( number::Int=0)
	position = number == 0 ? session.current_act + 1 :
		number < 0 ? session.current_act + number : number
	1 <= position <= length( session.activities) + 1 ||
		throw(BoundsError( session.activities, position))

	session.current_act = position
	focus!( guide, session.lab_num, position)
	save()

	askme()
end

#------------------------------------------------------------------------------#
"Prepare a teaching resource in the learner's workspace if requested."
function setup( library::String; force::Bool=false)
	isempty( session.home_dir) && error( "Start Anatta with go() first")
	occursin( r"^[A-Za-z0-9_-]+$", library) ||
		throw( ArgumentError( "Invalid library name"))
	source = joinpath( repository(), "src", "Development", library)
	isdir( source) || throw( ArgumentError( "Unavailable library: $library"))

	target = joinpath( session.home_dir, library)
	if ispath( target) && !force
		println( "Already available: $target")
		return target
	end
	cp( source, target; force=force)
	println( "Prepared $library in $target")

	target
end

#------------------------------------------------------------------------------#
"Ensure that the learner's home folder exists."
function setup()
	isempty( session.home_dir) && error( "Start Anatta with go() first")

	mkpath( session.home_dir)

	session.home_dir
end

#==============================================================================#
# Public learner commands
#==============================================================================#
"Start or resume a learner's session."
function go( learner::String="")
	if isempty( strip( learner))
		print( "Your name: ")
		learner = readline()
	end

	install!( session, learner)
	setup()
	home()
	lab!( session.lab_num, session.current_act)
end

#------------------------------------------------------------------------------#
"Welcome the learner and explain how Ani can help."
function ani()
	println( "Ani: Hi! I'm here to help you investigate and learn. :)")
	println( "You are currently in Lab $(session.lab_num), Activity $(session.current_act).")
	println()
	println( "Use askme() for the current task,")
	println( "    hint() for guidance,")
	println( "    reply(answer) to give your response, and")
	println( "    answer() to see an example.")
	println( "Use act!(), lab!(), home() and setup() to navigate.")
	println( "Ask ani(askme), ani(hint) or ani(reply) for details.")

	nothing
end

#------------------------------------------------------------------------------#
"Explain a learner command using its Julia documentation."
function ani( command::Function)
	information = Base.Docs.doc( command)
	if isnothing( information)
		println( "Ani: I haven't documented that command yet.")
	else
		display( information)
	end

	nothing
end

#------------------------------------------------------------------------------#
"Display the current lab number."
lab() = println( "Laboratory ", session.lab_num)

#------------------------------------------------------------------------------#
"Display the current Activity number."
act() = println( "Activity ", session.current_act, "/",
	length( session.activities))

#------------------------------------------------------------------------------#
"Show the current Activity, or report that this lab is complete."
function askme()
	if session.current_act > length( session.activities)
		println( "Lab $(session.lab_num) complete.")
		return nothing
	end
	act()
	pose( session.activities[session.current_act])
end

#------------------------------------------------------------------------------#
"Ask Ani for the next hint on the current Activity."
function hint( activity::Activity=session.activities[session.current_act])
	focus!( guide, session.lab_num, session.current_act)
	assist!( guide, activity)
end

#------------------------------------------------------------------------------#
"Ask Ani for a model explanation, without advancing the Activity."
function answer( activity::Activity=session.activities[session.current_act])
	focus!( guide, session.lab_num, session.current_act)
	explain!( guide, activity)
end

#------------------------------------------------------------------------------#
"Execute the current Activity's demonstration, if one exists."
function demo( activity::Activity=session.activities[session.current_act])
	isnothing( activity.demo) || Core.eval( @__MODULE__, activity.demo)

	nothing
end

#------------------------------------------------------------------------------#
"Pass the learner's evidence to success, then advance only on success."
function reply( response=nothing)
	activity = session.activities[session.current_act]
	focus!( guide, session.lab_num, session.current_act)
	guide.attempts += 1

	if evaluate( activity, response)
		congratulate()
		act!()
	else
		encourage!( guide)
	end

	nothing
end

#------------------------------------------------------------------------------#
"Return to the learner's working directory."
function home()
	isempty( session.home_dir) && error( "Start Anatta with go() first")
	cd( session.home_dir)
	session.home_dir
end

#------------------------------------------------------------------------------#
"Choose an existing working directory and persist the choice."
function home!( directory::String=pwd())
	isdir( directory) || throw( ArgumentError( "Not a directory: $directory"))
	session.home_dir = abspath( directory)
	save()
	home()
end

end # module Anatta
