#==============================================================================#
# Ani.jl - Learner-facing pedagogical assistance and its local state
#==============================================================================#

#==============================================================================#
# Public interface: Ani
#==============================================================================#
"""
    Ani()

A companion that tracks observable requests and attempts for one Activity.
These counters are not judgements of the learner's ability or feelings.
"""
mutable struct Ani
	activity_key::Tuple{Int,Int}
	attempts::Int
	hints_used::Int
	solutions_seen::Int
end

Ani() = Ani( (-1, -1), 0, 0, 0)

#==============================================================================#
# Implementation: learner support
#==============================================================================#
"Reset Activity-local observations when the learner changes Activity."
function focus!( guide::Ani, lab::Int, activity::Int)
	key = (lab, activity)
	
	if guide.activity_key != key
		guide.activity_key = key
		guide.attempts = 0
		guide.hints_used = 0
		guide.solutions_seen = 0
	end

	nothing
end

#------------------------------------------------------------------------------#
"Give the next available hint, or a safe fallback when none is authored."
function assist!( guide::Ani, activity::Activity)
	guide.hints_used += 1
	index = guide.hints_used

	if isempty( activity.hints)
		println( "Ani: I don't have a specific hint for this step yet.")
		println( "Try identifying what is given and what you need to explain.")
		println( "You can ask for answer() if one is available.")
	elseif index <= length( activity.hints)
		println( "Ani: ", activity.hints[index])
	else
		println( "Ani: We've looked at all my hints for this step.")
		println( "Try again, or ask for answer().")
	end

	nothing
end

#------------------------------------------------------------------------------#
"Reveal an authored model answer without marking the Activity successful."
function explain!( guide::Ani, activity::Activity)
	if isempty( strip( activity.answer))
		println( "Ani: No model answer has been written for this step yet.")
		println( "You may try again or discuss your reasoning in class.")
	else
		guide.solutions_seen += 1
		println( "Ani: Here's one possible explanation:")
		println( activity.answer)
		println( "This is an example, not necessarily the only valid answer.")
		println( "You can now try reply() again, or choose act!().")
	end

	nothing
end

#------------------------------------------------------------------------------#
"Offer help after repeated unsuccessful attempts, without imposing it."
function encourage!( guide::Ani)
	println( "Ani: Not quite yet. You can try again or ask for hint().")
	if guide.attempts >= 2
		println( "If you'd rather see an explanation, try answer().")
	end

	nothing
end
