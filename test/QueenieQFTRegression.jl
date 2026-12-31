#========================================================================================#
# QueenieQFTRegression.jl - Two-qubit quantum Fourier transform tests
# Place in Anatta/test/QueenieQFTRegression.jl
# Run from repository root: julia --project=. test/QueenieQFTRegression.jl
# No production code changes. This constructs the QFT from existing gates.
#========================================================================================#

using Test
using LinearAlgebra: I

const QUEENIE_SOURCE = joinpath(@__DIR__, "..", "src", "Development",
                               "Queenie", "Queenie.jl")
@test isfile(QUEENIE_SOURCE)
include(QUEENIE_SOURCE)
using .Queenie

const TOL = 1e-10

# Independent mathematical reference: F[j,k] = exp(2*pi*i*j*k/4)/2,
# where j and k are 0-based basis indices and qubit 1 is the MSB.
function reference_qft4()
	ComplexF64[exp(2pi * im * j * k / 4) / 2
	           for j in 0:3, k in 0:3]
end

# QFT circuit, including final bit-reversal SWAP.
# Controlled phase = diag(1,1,1,i), acting on qubits (1,2).
function qft2_circuit()
	phase = Operator(ComplexF64[1 0; 0 im])
	controlled_phase = ctrl(1, 2, phase)
	g_H()(1) ▷ controlled_phase ▷ g_H()(2) ▷ g_Swap(1, 2)
end

@testset "QFT: reference matrix is unitary" begin
	f = reference_qft4()
	@test isapprox(f' * f, Matrix{ComplexF64}(I, 4, 4); atol=TOL)
	@test isapprox(f * f', Matrix{ComplexF64}(I, 4, 4); atol=TOL)
end

@testset "QFT: gate circuit matches Fourier matrix on every basis state" begin
	f = reference_qft4()
	circuit = qft2_circuit()
	for k in 1:4
		initial = basis(2, k)
		before = copy(amps(initial))
		output = circuit(initial)
		@test isapprox(amps(output), f[:, k]; atol=TOL)
		@test amps(initial) == before
		@test isapprox(sum(abs2, amps(output)), 1.0; atol=TOL)
	end
end

@testset "QFT: phases and output probabilities" begin
	f = reference_qft4()
	for k in 1:4
		output = qft2_circuit()(basis(2, k))
		@test all(isapprox(probability(output, j), 0.25; atol=TOL)
		          for j in 1:4)
		@test isapprox(amps(output), f[:, k]; atol=TOL)
	end
end

@testset "QFT: inverse recovers every basis state" begin
	f_inverse = reference_qft4()'
	for k in 1:4
		original = basis(2, k)
		transformed = qft2_circuit()(original)
		recovered = Operator(Matrix(f_inverse))(transformed)
		@test isapprox(amps(recovered), amps(original); atol=TOL)
	end
end

@testset "QFT: equal superposition maps to zero frequency" begin
	uniform = (g_H()(1) ▷ g_H()(2))(bitket("00"))
	before = copy(amps(uniform))
	output = qft2_circuit()(uniform)
	@test isapprox(probability(output, "00"), 1.0; atol=TOL)
	@test all(isapprox(probability(output, j), 0.0; atol=TOL)
	          for j in 2:4)
	@test amps(uniform) == before
end

println("QFT regression completed. Review all test summaries.")
