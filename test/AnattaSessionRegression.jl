#==============================================================================#
# AnattaSessionRegression.jl - Learner progress and Activity behaviour
# Run separately: julia --project=. test/AnattaSessionRegression.jl
#==============================================================================#
using Test
include("../src/Anatta.jl")
using .Anatta

#------------------------------------------------------------------------------#
@testset "Activity evidence and demonstration" begin
	activity = Activity("Try: ", :(println("Demo")), "Think again", x -> x == 5)
	@test Anatta.evaluate(activity, 5)
	@test !Anatta.evaluate(activity, 4)
	@test isnothing(Anatta.pose(activity))
	@test Activity("Prompt", x -> true).success(nothing)
end

#------------------------------------------------------------------------------#
@testset "Session defaults and lab paths" begin
	s = Anatta.Session()
	@test s.current_act == 1
	@test isempty(s.activities)
	@test endswith(Anatta.labfile("repo", 600),
		joinpath("Labs", "Lab600.jl"))
	@test_throws ArgumentError Anatta.labfile("repo", -1)
end

#------------------------------------------------------------------------------#
@testset "Persistence without modifying the learner registry" begin
	# Use an isolated temporary directory, restoring global state afterwards.
	s = Anatta.session
	previous = (s.anatta_config, s.learner, s.home_dir,
		s.lab_num, s.current_act, copy(s.activities))
	try
		mktempdir() do directory
			s.anatta_config = directory
			s.learner = "TestLearner"
			s.home_dir = joinpath(directory, "workspace")
			s.lab_num = 600
			s.current_act = 2
			Anatta.save()
			s.current_act = 1
			Anatta.restore!(s)
			@test s.current_act == 2
			@test s.lab_num == 600
			@test isdir(s.home_dir)
		end
	finally
		s.anatta_config = previous[1]
		s.learner = previous[2]
		s.home_dir = previous[3]
		s.lab_num = previous[4]
		s.current_act = previous[5]
		s.activities = previous[6]
	end
end

#------------------------------------------------------------------------------#
@testset "Existing lab compatibility" begin
	activities = Anatta.read_lab(600)
	@test length(activities) == 13
	@test all(a -> a isa Activity, activities)
end

#==============================================================================#

## Existing laboratory compatibility

#------------------------------------------------------------------------------#
@testset "Lab000 compatibility" begin
	activities = Anatta.read_lab(0)

	@test length(activities) == 26
	@test all(a -> a isa Activity, activities)
end

#==============================================================================#

## Learner session restoration

#------------------------------------------------------------------------------#
@testset "Learner progress restoration" begin
	s = Anatta.session

	previous = (
		s.anatta_config,
		s.learner,
		s.home_dir,
		s.lab_num,
		s.current_act
	)

	try
		mktempdir() do directory
			s.anatta_config = directory
			s.learner = "RegressionLearner"
			s.home_dir = joinpath(directory, "Learner")
			s.lab_num = 600
			s.current_act = 7

			Anatta.save()

			s.current_act = 1
			Anatta.restore!(s)

			@test s.lab_num == 600
			@test s.current_act == 7
			@test isdir(s.home_dir)
		end
	finally
		s.anatta_config = previous[1]
		s.learner = previous[2]
		s.home_dir = previous[3]
		s.lab_num = previous[4]
		s.current_act = previous[5]
	end
end

#==============================================================================#

## Queenie resource preparation

#------------------------------------------------------------------------------#
@testset "Queenie setup" begin
	s = Anatta.session
	previous_home = s.home_dir

	try
		mktempdir() do directory
			s.home_dir = directory

			target = Anatta.setup("Queenie")

			@test isdir(target)
			@test isfile(joinpath(target, "Queenie.jl"))
			@test isfile(joinpath(target, "Operators.jl"))
			@test isfile(joinpath(target, "States.jl"))
			@test isfile(joinpath(target, "Tensors.jl"))
		end
	finally
		s.home_dir = previous_home
	end
end

