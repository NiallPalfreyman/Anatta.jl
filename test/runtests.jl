using Anatta
using Test

include("../src/Development/Queenie/Queenie.jl")
using .Queenie

@testset "Queenie sequential gates" begin

	A = g_H()
	B = g_X()
	C = g_Z()

	# Check that grouping does not change the result.
	left  = (A >> B) >> C
	right = A >> (B >> C)

	@test isclose(left(OFF), right(OFF))

	# Check the order of execution.
	expected = C(B(A(OFF)))

	@test isclose(left(OFF), expected)

	# Check that sequences are flattened.
	@test length(left.steps) == 3
	@test length(right.steps) == 3

	# Check that gate application preserves its input.
	initial = bitket("00")
	original = copy(initial)

	circuit = g_H() >> c_Not(1, 2)
	result = circuit(initial)

	@test isclose(initial, original)

	# Check that the Bell state was constructed correctly.
	expected = normalise(
		bitket("00") + bitket("11")
	)

	@test isclose(result, expected)
end

@testset "Queenie tensor operations" begin

	# ----------------------------------------------------------
	# Kronecker product
	# ----------------------------------------------------------

	ψ = kron(UP, DOWN)

	@test nbits(ψ) == 2
	@test isclose(ψ, bitket("01"))

	# ----------------------------------------------------------
	# Kronecker power
	# ----------------------------------------------------------

	ψ = kpow(UP, 3)

	@test nbits(ψ) == 3
	@test isclose(ψ, bitket("000"))

	# ----------------------------------------------------------
	# Tensor-product associativity
	# ----------------------------------------------------------

	a = kron(kron(UP, DOWN), UP)
	b = kron(UP, kron(DOWN, UP))

	@test isclose(a, b)

	# ----------------------------------------------------------
	# Kronecker power consistency
	# ----------------------------------------------------------

	a = kpow(DOWN, 3)
	b = kron(DOWN, kron(DOWN, DOWN))

	@test isclose(a, b)

end
