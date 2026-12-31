#========================================================================================#
# QueenieDeutschRegression.jl - Four-oracle Deutsch regression
# Place in Anatta/test/QueenieDeutschRegression.jl
# Execute from repository root: julia --project=. test/QueenieDeutschRegression.jl
# No production files are modified.
#========================================================================================#

using Test

const QUEENIE_SOURCE = joinpath(@__DIR__, "..", "src", "Development",
                               "Queenie", "Queenie.jl")

@test isfile(QUEENIE_SOURCE)
include(QUEENIE_SOURCE)
using .Queenie

const TOL = 1e-10

# Each oracle maps |x,y> to |x,y xor f(x)>.
# All four functions are represented by reversible two-qubit circuits.
function deutsch_oracle(kind::Symbol)
	if kind == :constant_zero
		return g_Id()(1) ▷ g_Id()(2)
	elseif kind == :constant_one
		return g_X()(2)
	elseif kind == :identity
		return c_Not(1, 2)
	elseif kind == :negation
		return c_Not(1, 2) ▷ g_X()(2)
	end
	throw(ArgumentError("Unknown oracle: $kind"))
end

function function_value(kind::Symbol, x::Int)
	kind == :constant_zero && return 0
	kind == :constant_one && return 1
	kind == :identity && return x
	kind == :negation && return 1 - x
	throw(ArgumentError("Unknown oracle: $kind"))
end

function deutsch_result(kind::Symbol)
	# Prepare |0,1>, then |+,->. The oracle is called exactly once.
	initial = bitket("01")
	preparation = g_H()(1) ▷ g_H()(2)
	prepared = preparation(initial)
	before = copy(amps(prepared))
	queried = deutsch_oracle(kind)(prepared)
	final = g_H()(1)(queried)
	p_constant = probability(final, "00") + probability(final, "01")
	p_balanced = probability(final, "10") + probability(final, "11")
	return (; initial, prepared, before, queried, final,
	          p_constant, p_balanced)
end

@testset "Deutsch: oracle truth tables" begin
	for kind in (:constant_zero, :constant_one, :identity, :negation)
		oracle = deutsch_oracle(kind)
		for x in 0:1, y in 0:1
			input = bitket("$x$y")
			before = copy(amps(input))
			output = oracle(input)
			expected = bitket("$x$(xor(y, function_value(kind, x)))")
			@test isapprox(amps(output), amps(expected); atol=TOL)
			@test amps(input) == before
		end
	end
end

@testset "Deutsch: one oracle query classifies all four functions" begin
	for kind in (:constant_zero, :constant_one, :identity, :negation)
		result = deutsch_result(kind)
		is_constant = kind in (:constant_zero, :constant_one)
		@test isapprox(result.p_constant, is_constant ? 1.0 : 0.0; atol=TOL)
		@test isapprox(result.p_balanced, is_constant ? 0.0 : 1.0; atol=TOL)
		@test isapprox(sum(abs2, amps(result.final)), 1.0; atol=TOL)
		@test amps(result.prepared) == result.before
	end
end

@testset "Deutsch: oracle classification agrees with classical property" begin
	for kind in (:constant_zero, :constant_one, :identity, :negation)
		classical_constant = function_value(kind, 0) == function_value(kind, 1)
		quantum_constant = deutsch_result(kind).p_constant > 0.5
		@test quantum_constant == classical_constant
	end
end

println("Deutsch regression completed. Review all test summaries.")
