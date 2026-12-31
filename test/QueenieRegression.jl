#========================================================================================#
# QueenieRegression.jl - Baseline regression tests for Queenie
# Place in Anatta/test/QueenieRegression.jl. Do not modify production sources.
# Run from the repository root: julia --project=. test/QueenieRegression.jl
#========================================================================================#

using Test
using LinearAlgebra: norm

const QUEENIE_SOURCE = joinpath(@__DIR__, "..", "src", "Development",
                               "Queenie", "Queenie.jl")

@testset "Queenie: load and basic public interface" begin
	@test isfile(QUEENIE_SOURCE)
end

if !isfile(QUEENIE_SOURCE)
	error("Queenie source not found at $QUEENIE_SOURCE")
end

include(QUEENIE_SOURCE)
using .Queenie

# Use fresh basis states throughout; do not depend on mutable global constants.
const TOL = 1e-10

@testset "Queenie: normalisation does not mutate its input" begin
	original = ket([2.0, 1.0])
	before = copy(amps(original))
	result = normalise(original)
	@test amps(original) == before
	@test isapprox(norm(amps(result)), 1.0; atol=TOL)
	@test isapprox(amps(result), ComplexF64[2, 1] / sqrt(5); atol=TOL)
end

@testset "Queenie: non-mutating one-qubit gate" begin
	original = bitket("0")
	before = copy(amps(original))
	result = g_H()(original)
	@test amps(original) == before
	@test isapprox(amps(result), ComplexF64[1, 1] / sqrt(2); atol=TOL)
end

@testset "Queenie: two-qubit Bell circuit" begin
	initial = bitket("00")
	initial_copy = copy(amps(initial))
	@test amps(initial) == ComplexF64[1, 0, 0, 0]
	@test isapprox(norm(amps(initial)), 1.0; atol=TOL)

	after_h = g_H()(1)(initial)
	@test amps(initial) == initial_copy
	@test isapprox(amps(after_h),
	               ComplexF64[1, 0, 1, 0] / sqrt(2); atol=TOL)

	h_copy = copy(amps(after_h))
	bell = c_Not(1, 2)(after_h)
	@test amps(after_h) == h_copy
	@test isapprox(amps(bell),
	               ComplexF64[1, 0, 0, 1] / sqrt(2); atol=TOL)
	@test isapprox(sum(abs2, amps(bell)), 1.0; atol=TOL)
	@test all(isapprox(probability(bell, i), p; atol=TOL)
	          for (i, p) in enumerate((0.5, 0.0, 0.0, 0.5)))
end

@testset "Queenie: composed circuit does not mutate input" begin
	initial = bitket("00")
	before = copy(amps(initial))
	circuit = g_H()(1) ▷ c_Not(1, 2)
	result = circuit(initial)
	@test amps(initial) == before
	@test isapprox(amps(result),
	               ComplexF64[1, 0, 0, 1] / sqrt(2); atol=TOL)
end

@testset "Queenie: reversed control and nonadjacent targets" begin
	@test isapprox(amps(c_Not(2, 1)(bitket("01"))),
	               amps(bitket("11")); atol=TOL)
	@test isapprox(amps(c_Not(1, 3)(bitket("100"))),
	               amps(bitket("101")); atol=TOL)
end

@testset "Queenie: reduced Bell density state" begin
	bell = normalise(bitket("00") + bitket("11"))
	rho = DensityState(bell)
	for qubit in (1, 2)
		reduced = Queenie.partialtrace(rho, qubit)
		@test isapprox(reduced.matrix,
		               ComplexF64[0.5 0; 0 0.5]; atol=TOL)
	end
end

@testset "Queenie: invalid target is rejected without mutation" begin
	initial = bitket("00")
	before = copy(amps(initial))
	@test_throws BoundsError apply!(initial, g_X(), [3])
	@test amps(initial) == before
end

println("Queenie baseline regression completed. Review all Test results.")
