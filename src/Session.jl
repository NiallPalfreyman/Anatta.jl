#==============================================================================#
# Session.jl - The learner's Activities and persistent session state
# Every definition is intended to be readable by a learner.
#==============================================================================#

#==============================================================================#
# Public interface: Activity and Session
#==============================================================================#
"""
    Activity(prompt, [demo], [hint], [success])

A step in a learning narrative. Existing positional constructors remain valid.
Progressive hints and a model answer are positional arguments. The model
answer is not the success criterion.
"""
struct Activity
	prompt::String
	demo::Union{Expr,Nothing}
	hint::String
	success::Function
	hints::Vector{String}
	answer::String
end

#------------------------------------------------------------------------------#
"Keep the original four-field constructor for existing labs."
Activity( prompt::String, demo::Union{Expr,Nothing}, hint::String,
	success::Function) =
	Activity( prompt, demo, hint, success,
		 isempty( strip( hint)) ? String[] : [hint], "")

#------------------------------------------------------------------------------#
"Create an Activity with progressive hints and an explanatory answer."
function Activity( prompt::String, hints::Vector{String}, answer::String,
	success::Function=x->true)
	Activity( prompt, nothing, "", success, copy( hints), answer)
end

#------------------------------------------------------------------------------#
"Create an Activity with a demonstration and progressive assistance."
function Activity( prompt::String, demo::Expr, hints::Vector{String},
	answer::String, success::Function=x->true)
	Activity( prompt, demo, "", success, copy( hints), answer)
end

#------------------------------------------------------------------------------#
Activity( prompt::String) =
    Activity( prompt, nothing, "", x->true)
Activity( prompt::String, hint::String, success::Function) =
	Activity( prompt, nothing, hint, success)
Activity( prompt::String, hint::String) =
	Activity( prompt, nothing, hint, x->true)
Activity( prompt::String, success::Function) =
	Activity( prompt, nothing, "", success)
Activity( prompt::String, demo::Expr, hint::String="") =
	Activity( prompt, demo, hint, x->true)
Activity( prompt::String, demo::Expr, success::Function) =
	Activity( prompt, demo, "", success)

#------------------------------------------------------------------------------#
"""
    Session()

The learner's position in Anatta. The paths and progress can be saved;
Activities themselves are reconstructed from the lab source when resuming.
"""
mutable struct Session
	anatta_home::String
	anatta_config::String
	home_dir::String
	learner::String
	lab_num::Int
	current_act::Int
	activities::Vector{Activity}
end

Session() = Session( "", "", "", "", 0, 1, Activity[])

#==============================================================================#
# Implementation: presenting and assessing Activities
#==============================================================================#
"Show a prompt, then run its optional demonstration in Anatta's scope."
function pose( activity::Activity)
	print( activity.prompt)
	if !isnothing( activity.demo)
		Core.eval( @__MODULE__, activity.demo)
	end

	nothing
end

#------------------------------------------------------------------------------#
"Test the learner's evidence without changing their position."
function evaluate( activity::Activity, response)
	result = activity.success( response)
	result isa Bool || throw( ArgumentError( "success must return Bool"))
	result
end

#------------------------------------------------------------------------------#
"A short acknowledgement of successful work."
congratulate() = println( "Well done. Let's continue.")

#------------------------------------------------------------------------------#
"An invitation to reconsider an unsuccessful response."
function commiserate( activity::Activity)
	println("Not quite yet. Try again, or ask for a hint.")

	nothing
end

#------------------------------------------------------------------------------#
"Return the absolute path of a numbered lab in the repository."
function labfile( repository::String, number::Int)
	number >= 0 || throw( ArgumentError( "Lab number must be nonnegative"))
	joinpath( repository, "Labs", "Lab$(lpad(number, 3, '0')).jl")
end
