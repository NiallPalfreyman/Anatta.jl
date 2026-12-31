#========================================================================================#
# QueenieGroverRegression.jl - Small Grover search regression
# Place in Anatta/test/QueenieGroverRegression.jl
# Execute from repository root: julia --project=. test/QueenieGroverRegression.jl
# Tests only: no production source changes, no new Queenie API required.
#========================================================================================#

using Test
using LinearAlgebra: I, Diagonal

const QUEENIE_SOURCE = joinpath(@__DIR__, "..", "src", "Development",
                               "Queenie", "Queenie.jl")
@test isfile(QUEENIE_SOURCE)
include(QUEENIE_SOURCE)
using .Queenie

const TOL = 1e-10

# Two-qubit equal superposition: |s> = (|00>+|01>+|10>+|11>)/2.
function equal_superposition()
	(g_H()(1) ▷ g_H()(2))(bitket("00"))
end

# Mark exactly one basis state with a minus sign, without changing its weight.
function phase_oracle(target::Int)
	1 <= target <= 4 || throw(ArgumentError("Target must be 1:4"))
	diagonal = ones(ComplexF64, 4)
	diagonal[target] = -1
	Operator(Matrix(Diagonal(diagonal)))
end

# Reflection about |s>: D = 2|s><s| - I.
function diffusion_operator()
	s = amps(equal_superposition())
	Operator(2 .* (s * s') - Matrix{ComplexF64}(I, 4, 4))
end

function grover_state(target::Int, iterations::Int)
	iterations >= 0 || throw(ArgumentError("Iterations must be nonnegative"))
	state = equal_superposition()
	oracle = phase_oracle(target)
	diffusion = diffusion_operator()
	for _ in 1:iterations
		state = diffusion(oracle(state))
	end
	state
end

@testset "Grover: preparation and normalisation" begin
	s = equal_superposition()
	@test isapprox(amps(s), fill(0.5 + 0im, 4); atol=TOL)
	@test isapprox(sum(abs2, amps(s)), 1.0; atol=TOL)
	@test all(isapprox(probability(s, i), 0.25; atol=TOL)
	          for i in 1:4)
end

@testset "Grover: oracle changes only marked phase" begin
	for target in 1:4
		initial = equal_superposition()
		before = copy(amps(initial))
		marked = phase_oracle(target)(initial)
		@test amps(initial) == before
		@test all(isapprox(probability(marked, i), 0.25; atol=TOL)
		          for i in 1:4)
		@test isapprox(amps(marked)[target], -0.5 + 0im; atol=TOL)
		@test all(isapprox(amps(marked)[i], 0.5 + 0im; atol=TOL)
		          for i in 1:4 if i != target)
	end
end

@testset "Grover: diffusion reflection and inverse" begin
	d = diffusion_operator()
	@test isunitary(d)
	@test isapprox(matrix(d) * matrix(d),
	               Matrix{ComplexF64}(I, 4, 4); atol=TOL)
	s = equal_superposition()
	@test isapprox(amps(d(s)), amps(s); atol=TOL)
end

@testset "Grover: one iteration finds each target" begin
	for target in 1:4
		result = grover_state(target, 1)
		@test isapprox(probability(result, target), 1.0; atol=TOL)
		@test all(isapprox(probability(result, i), 0.0; atol=TOL)
		          for i in 1:4 if i != target)
		@test isapprox(sum(abs2, amps(result)), 1.0; atol=TOL)
	end
end

@testset "Grover: over-rotation reduces success" begin
	for target in 1:4
		@test isapprox(probability(grover_state(target, 0), target),
		               0.25; atol=TOL)
		@test isapprox(probability(grover_state(target, 1), target),
		               1.0; atol=TOL)
		@test isapprox(probability(grover_state(target, 2), target),
		               0.25; atol=TOL)
	end
end

println("Grover regression completed. Review all test summaries.")
