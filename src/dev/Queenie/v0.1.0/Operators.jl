#==============================================================================#
# Operators.jl
#
# Queenie local operators, sequential and parallel circuits.
# Requires the user's current States.jl and Tensors.jl in this directory.
#
# Author: Niall Palfreyman, 14/12/2026
#==============================================================================#
module Operators

#------------------------------------------------------------------------------
# Dependencies
#------------------------------------------------------------------------------
using LinearAlgebra: I, tr, mul!

include("States.jl")
using .States
import .States: nbits, ishermitian, isunitary
import .States.Tensors

#------------------------------------------------------------------------------
# Exports
#------------------------------------------------------------------------------
export Operator, GateApplication, GateSequence, GateParallel, apply!, matrix,
	   trace, projector, ▷, rotation, g_Id, g_X, g_Y, g_Z, g_Not,
	   s_x, s_y, s_z, g_H, g_Rx, g_Ry, g_Rz, g_Swap,
	   c_Not, c_Not0, cc_Not, g_Toffoli, ctrl, demo, test

# Re-export States:
export	State, DensityState, ket, bra, qubit, basis, bitket, off, on, OFF, ON,
		isket, isbra, nbits, amps, normalise, normalise!, isnormalised,
		density, mixture, purity, probability, prob, phase, proborder,
		bitindex, bitstring, decindex, basislabel, tensorview, statefromtensor

# Re-export Tensors:
export	Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
		ishermitian, isunitary, ispermutation

#------------------------------------------------------------------------------
# Operator
#------------------------------------------------------------------------------
"""A local 2^k by 2^k matrix, independent of register size."""
struct Operator <: Tensor{ComplexF64,2}
	matrix::Matrix{ComplexF64}

	function Operator( M::AbstractMatrix )
		n, m = size(M)
		n == m && n >= 2 && ispow2(n) ||
			throw(ArgumentError("Operator must be square, of dimension 2^k with k >= 1"))

		new( ComplexF64.(M))
	end
end

#------------------------------------------------------------------------------
# AbstractArray interface
#------------------------------------------------------------------------------
Base.IndexStyle( ::Type{Operator})		= IndexCartesian()
Base.size( op::Operator)				= size(op.matrix)
Base.axes( op::Operator)				= axes(op.matrix)
Base.getindex( op::Operator, i::Integer, j::Integer) = op.matrix[i,j]

#------------------------------------------------------------------------------
# Operators
#------------------------------------------------------------------------------
nbits( op::Operator)					= trailing_zeros(size(op,1))
Base.adjoint( op::Operator)				= Operator(Matrix(adjoint(op.matrix)))
ishermitian( op::Operator)				= Tensors.ishermitian(op.matrix)
isunitary( op::Operator)				= Tensors.isunitary(op.matrix)
trace( op::Operator)					= tr(op.matrix)

Base.:*( a::Operator, b::Operator)		= Operator(a.matrix*b.matrix)
Base.:*( z::Number, op::Operator)		= Operator(z.*op.matrix)
Base.:*( op::Operator, z::Number)		= z*op
Base.:+( a::Operator, b::Operator)		= Operator(a.matrix+b.matrix)
Base.:-( a::Operator, b::Operator)		= Operator(a.matrix-b.matrix)
Base.kron( a::Operator, b::Operator)	= Operator(kron(a.matrix,b.matrix))

#------------------------------------------------------------------------------
"""Project onto a normalised ket; this is not a complete measurement."""
function projector(ψ::State)
	isket(ψ) || throw(ArgumentError("Projector requires a ket"))
	isnormalised(ψ) || throw(ArgumentError("Projector requires a normalised ket"))
	v = amps(ψ)
	Operator(v*v')
end

#------------------------------------------------------------------------------
# Gate application
#------------------------------------------------------------------------------
# An abstract supertype avoids Any while allowing nested circuit structures.
abstract type AbstractCircuitStep end

"""Place a local operator on an ordered list of 1-based qubit indices."""
struct GateApplication <: AbstractCircuitStep
	op::Operator
	targets::Vector{Int}

	function GateApplication( op::Operator, targets::AbstractVector{<:Integer})
		t = Int.(targets)
		length(t) == nbits(op) ||
			throw(DimensionMismatch("Operator width does not match target count"))
		all(>(0), t) || throw(ArgumentError("Qubit indices must be positive"))
		length(unique(t)) == length(t) ||
			throw(ArgumentError("Target qubits must be distinct from each other"))
		
		new(op, t)
	end
end

#------------------------------------------------------------------------------
"""Sequential circuit. Steps may be placed gates or parallel groups."""
struct GateSequence <: AbstractCircuitStep
	steps::Vector{AbstractCircuitStep}

	GateSequence( steps::AbstractVector{<:AbstractCircuitStep}) =
		new(AbstractCircuitStep[steps...])
end

#------------------------------------------------------------------------------
"""
	GateParallel(branches)

Independent circuits on disjoint qubits. Branch structure is retained for
inspection; execution is sequential internally because the branches commute.
"""
struct GateParallel <: AbstractCircuitStep
	branches::Vector{GateSequence}
	function GateParallel(branches::AbstractVector{<:GateSequence})
		isempty(branches) && throw(ArgumentError("Parallel group must have branches"))
		qbs_so_far = Set{Int}()
		for branch in branches
			qubits = _usedqubits(branch)
			isempty(intersect(qbs_so_far, qubits)) ||
				throw(ArgumentError("Parallel branches must use disjoint qubits"))
			union!(qbs_so_far, qubits)
		end

		new(collect(branches))
	end
end

const GateStep = Union{Operator,GateApplication,GateSequence,GateParallel}
const PlacedStep = Union{GateApplication,GateSequence,GateParallel}

#------------------------------------------------------------------------------
_usedqubits(ga::GateApplication) = Set(ga.targets)
function _usedqubits(gs::GateSequence)
	result = Set{Int}()
	for step in gs.steps
		union!(result, _usedqubits(step))
	end
	result
end

function _usedqubits(gp::GateParallel)
	result = Set{Int}()
	for branch in gp.branches
		union!(result, _usedqubits(branch))
	end
	result
end

#------------------------------------------------------------------------------
nbits(ga::GateApplication) = maximum(ga.targets)
nbits(gs::GateSequence) = isempty(gs.steps) ? 0 : maximum(nbits, gs.steps)
nbits(gp::GateParallel) = maximum(nbits, gp.branches)

#------------------------------------------------------------------------------
# Turn an unplaced local operator into a gate on qubits 1:nbits(op).
_placed(op::Operator) = GateApplication(op, collect(1:nbits(op)))
_placed(step::AbstractCircuitStep) = step
_sequence(gs::GateSequence) = gs
_sequence(x::Union{Operator,GateApplication,GateParallel}) =
	GateSequence(AbstractCircuitStep[_placed(x)])

#------------------------------------------------------------------------------
# Flatten only sequential nesting. Parallel branches remain identifiable.
_steps(gs::GateSequence) = copy(gs.steps)
_steps(x::Union{Operator,GateApplication,GateParallel}) =
	AbstractCircuitStep[_placed(x)]

#------------------------------------------------------------------------------
"""
	a ▷ b

Sequential circuit: execute `a`, then `b`. Unplaced operators default to
qubits 1:nbits(op). Sequential brackets flatten; parallel groups remain intact.
"""
▷(a::GateStep, b::GateStep) = GateSequence(vcat(_steps(a), _steps(b)))

#------------------------------------------------------------------------------
"""Mathematical composition: `a ∘ b` executes `b` first, then `a`."""
Base.:∘(a::GateStep, b::GateStep) = GateSequence(vcat(_steps(b), _steps(a)))

#------------------------------------------------------------------------------
# A placed/circuit tensor product means independent, parallel branches.
# Operator ⊗ Operator above retains ordinary Kronecker-matrix semantics.
_branches(gp::GateParallel) = copy(gp.branches)
_branches(x::Union{Operator,GateApplication,GateSequence}) = GateSequence[_sequence(x)]

#------------------------------------------------------------------------------
"""
	a ⊗ b

For placed gates/circuits, build a parallel group with disjoint qubit sets.
For two unplaced Operators, ⊗ retains the ordinary Kronecker matrix product.
"""
Base.kron(a::PlacedStep, b::GateStep) =
	GateParallel(vcat(_branches(a), _branches(b)))
Base.kron(a::Operator, b::PlacedStep) =
	GateParallel(vcat(_branches(a), _branches(b)))

#------------------------------------------------------------------------------
# apply! is the core method of our algorithm. It implements a direct state-vector gate
# application engine using the tensor-product structure of the computational basis.
#------------------------------------------------------------------------------
"""
	apply!( ψ::State, op::Operator, targets::AbstractVector{<:Integer})

Apply op to the specified target qubits of ψ, modifying ψ in place.

Qubits are numbered from 1, with qubit 1 the most significant bit.
Target order is significant: for CNOT, [2,5] means control 2, target 5.

The algorithm applies the small local gate matrix to globally independent groups
of amplitudes without constructing a full-register, highly sparse operator matrix.
"""
function apply!( ψ::State, op::Operator, targets::AbstractVector{<:Integer})
	# 1. Validate the State and target qubits.
	isket(ψ) || throw(ArgumentError("Gate application requires a ket"))

	nqubits = nbits(ψ)								# Total number of qubits in State ψ
	targetqubits = Int.(targets)					# Save the target order: it determines the
	ntargets = length(targetqubits)                	# number of bits in the local Gate op.

	ntargets == nbits(op) ||
		throw(DimensionMismatch("Operator width and targets differ"))
	all(q -> 1 <= q <= nqubits, targetqubits) ||
		throw(BoundsError(1:nqubits, targetqubits))
	length(unique(targetqubits)) == ntargets ||
		throw(ArgumentError("Target qubits must be distinct"))

	# 2. Identify the bit positions addressed by the gate. Qubit q occupies bit position
	# nqubits-q in the binary index, eg: qubit 1 -> 10000, qubit 3 -> 00100. These masks
	# allow us to access amplitudes without needing to reshape or permute the State:
	targetmasks = [1 << (nqubits-q) for q in targetqubits]		# Fold all masks into a single
	combinedmask = foldl(|, targetmasks; init=0)				# mask: 01000 | 00001 = 01001

	# 3. Precompute offsets for all 2^k target-bit configurations. The amplitudes targeted by
	# such configuration form a Block. The first target is the MSB of each configuration.
	blocksize = 1 << ntargets
	offsets = Vector{Int}(undef, blocksize)

	for configuration in 0:(blocksize-1)
		offset = 0

		for position in 1:ntargets
			bit = (configuration >> (ntargets-position)) & 1
			bit == 1 && (offset |= targetmasks[position])
		end

		offsets[configuration+1] = offset
	end

	# 4. Allocate working vectors and access the State's amplitudes.
	inputblock = Vector{ComplexF64}(undef, blocksize)
	outputblock = similar(inputblock)
	amplitudes = amps(ψ)

	# 5. Process each independent group of amplitudes. A group base has all (local) target
	# bits zero. Binary indices are 0-based internally; add 1 when indexing Julia arrays.
	@inbounds for groupbase in 0:(length(amplitudes)-1)
		(groupbase & combinedmask) == 0 || continue

		for i in 1:blocksize
 			# Write this global gate input amplitude into the local gate's i-th input:
			inputblock[i] = amplitudes[groupbase + offsets[i] + 1]
		end

		mul!(outputblock, op.matrix, inputblock)		# Apply the 2^k × 2^k local matrix.

		for i in 1:blocksize
			# Write transformed amplitude directly back into the i-th amplitude of ψ:
			amplitudes[groupbase + offsets[i] + 1] = outputblock[i]
		end
	end

	ψ
end

#------------------------------------------------------------------------------
"""
	(op::Operator)( ψ::State, q::Int=1)

Apply the Operator op to the State ψ at the q-th bit. Note that op is applied to ψ, and so
cannot address more bits than are available in ψ: q+width-1 <= nbits(ψ). The argument q
specifies the starting qubit index (1-based) for the application of the operator.
"""
function (op::Operator)( ψ::State, q::Int=1)
	width = nbits(op)
	1 <= q && q+width-1 <= nbits(ψ) ||
		throw(BoundsError(1:nbits(ψ), q:(q+width-1)))

	result = State(ψ.amp)
	apply!( result, op, collect(q:q+width-1))
end

""" Invoke the Operator op on the State ψ using prevalidated GateApplication targets. """
function (op::Operator)( ψ::State, targets::AbstractVector{<:Integer})
	result = State(ψ.amp)
	apply!( result, op, targets)
end

(op::Operator)(q::Int) = GateApplication(op, collect(q:q+nbits(op)-1))
(op::Operator)(targets::AbstractVector{<:Integer}) = GateApplication(op, targets)

#------------------------------------------------------------------------------
""" Invoke an individual GateApplication on the State ψ. """
function (ga::GateApplication)( ψ::State)
	result = State(ψ.amp)
	apply!( result, ga.op, ga.targets)
end

#------------------------------------------------------------------------------
"""
Apply a Gate-Sequence, -Application or -Parallel to the State ψ.
"""
function apply!(ψ::State, ga::GateApplication)
	apply!(ψ, ga.op, ga.targets)
end

function apply!(ψ::State, gs::GateSequence)
	for step in gs.steps
		apply!(ψ, step)
	end
	ψ
end

function apply!(ψ::State, gp::GateParallel)
	for branch in gp.branches
		apply!(ψ, branch)
	end
	ψ
end

#------------------------------------------------------------------------------
"""Apply a circuit or parallel group without changing the original ket."""
function (c::Union{GateSequence,GateParallel})(ψ::State)
	result = State(ψ.amp)
	apply!(result, c)
end

#==============================================================================#
# Single-qubit (and so local) gates. local operators may be composed directly without
# placement. Their multiplication retains conventional matrix algebra: A*B acts B first.
#------------------------------------------------------------------------------
g_Id()		= Operator(Matrix{ComplexF64}(I,2,2))		# Identity gate
g_X()		= Operator([0 1; 1 0])						# X gate (NOT)
g_Y()		= Operator([0 -im; im 0])					# Y gate
g_Z()		= Operator([1 0; 0 -1])						# Z gate
g_H()		= Operator([1 1; 1 -1] ./ sqrt(2))			# Hadamard gate
const g_Not	= g_X										# X gate (NOT)
const s_x	= g_X()										# Pauli X
const s_y	= g_Y()										# Pauli Y
const s_z	= g_Z()										# Pauli Z

#------------------------------------------------------------------------------
# Local rotations
function rotation(axis::AbstractVector{<:Real}, θ::Real)
	length(axis)==3 && isapprox(sum(abs2,axis),1;atol=1e-10) ||
		throw(ArgumentError("Rotation axis must be a real unit 3-vector"))

	σ = axis[1]*s_x.matrix + axis[2]*s_y.matrix + axis[3]*s_z.matrix
	Operator(
		(cos(θ/2) * Matrix{ComplexF64}(I,2,2)) - (im*sin(θ/2) * σ)
	)
end
"Anticlockwise rotation about the X-axis by angle θ (in radians)."
g_Rx( θ::Real=π/2) = rotation( [1.0,0,0], θ)
"Anticlockwise rotation about the Y-axis by angle θ (in radians)."
g_Ry( θ::Real=π/2) = rotation( [0.0,1,0], θ)
"Anticlockwise rotation about the Z-axis by angle θ (in radians)."
g_Rz( θ::Real=π/2) = rotation( [0.0,0,1], θ)

#------------------------------------------------------------------------------
"Local, two-qubit SWAP gate. Swaps the states of two adjacent qubits."
g_Swap() = Operator( ComplexF64[1 0 0 0; 0 0 1 0; 0 1 0 0; 0 0 0 1])
"Nonlocal, placed SWAP gate. Swaps the states of any two distinct qubits."
g_Swap( qbx1::Int, qbx2::Int) = GateApplication( g_Swap(), [qbx1,qbx2])

#------------------------------------------------------------------------------
# Non-locally controlled gates
#------------------------------------------------------------------------------
"""Construct a controlled local matrix, activated by control bit 1 or 0."""
function _controlled_matrix( op::Operator; onzero::Bool=false)
	d = size(op,1)
	M = zeros(ComplexF64,2d,2d)
	if onzero
		M[1:d,1:d] .= op.matrix
		M[d+1:2d,d+1:2d] .= Matrix{ComplexF64}(I,d,d)
	else
		M[1:d,1:d] .= Matrix{ComplexF64}(I,d,d)
		M[d+1:2d,d+1:2d] .= op.matrix
	end

	Operator(M)
end

#------------------------------------------------------------------------------
"""Single-bit controlled local operator."""
function ctrl( control::Int, target::Int, op::Operator)
	nbits(op)==1 || throw(ArgumentError(
		"Use ctrl(control, targets, op) for multi-qubit targets"))

	GateApplication( _controlled_matrix(op), [control,target])
end

"""Multi-bit controlled local operator. targets are ordered, not sorted"""
ctrl( control::Int, targets::AbstractVector{<:Integer}, op::Operator) =
	GateApplication( _controlled_matrix(op), [[control]; Int.(targets)] )

#------------------------------------------------------------------------------
"""Controlled NOT gate"""
c_Not( control::Int=1, target::Int=2) = ctrl( control, target, g_X())

"""Controlled NOT on zero"""
c_Not0(control::Int=1,target::Int=2) =
	GateApplication(_controlled_matrix(g_X();onzero=true),[control,target])

"""Controlled controlled NOT (Toffoli) gate"""
function cc_Not(c1::Int=1,c2::Int=2,target::Int=3)
	GateApplication(_controlled_matrix(_controlled_matrix(g_X())),[c1,c2,target])
end
const g_Toffoli = cc_Not

#==============================================================================#
# Represent placed, multi-bit Operator as a densely filled matrix operator.
#------------------------------------------------------------------------------
"""
Return the full 2^n × 2^n matrix operator of a AbstractCircuitStep acting on an n-qubit
register. Note: Dense matrices are for inspection, not large-register simulation.
"""
function matrix(c::AbstractCircuitStep, n::Int=nbits(c))
	n >= 1 && nbits(c) <= n || throw(ArgumentError("Register too small"))

	d = 1 << n
	M = Matrix{ComplexF64}(undef, d, d)
	for j in 1:d
		M[:,j] = amps(c(basis(n,j)))
	end

	Operator(M)
end

matrix(op::Operator) = op.matrix

#==============================================================================#
# Display methods
#------------------------------------------------------------------------------
"""
	string( op::Operator)

Represent the Operator op as a String.
"""
function Base.string( op::Operator)
	string( nbits(op), "-qubit Operator:\n", @invoke Base.string( op::Tensor))
end
Base.String( op::Operator) = string(op)

#------------------------------------------------------------------------------
"""
	Base.show( io::IO, op::Operator)

Display the given Operator op in single-line format.
"""
function Base.show( io::IO, op::Operator)
	print( io, string(op))
end
Base.show(io::IO, ga::GateApplication)	= print( io, "GateApplication(", ga.targets, ")")
Base.show(io::IO, gs::GateSequence)		= print( io, "GateSequence(", length(gs.steps), " steps)")
Base.show(io::IO, gp::GateParallel)		= print( io, "GateParallel(", length(gp.branches), " branches)")

#------------------------------------------------------------------------------
"""
	Base.show( io::IO, ::MIME"text/plain", op::Operator)

Display the Operator op in verbose format.
"""
function Base.show( io::IO, ::MIME"text/plain", op::Operator)
	print( io, nbits(op), "-qubit Operator: ")
	@invoke Base.show( io, MIME("text/plain"), op::Tensor)
end

#=============================================================================#
# Demonstrate and test methods
#------------------------------------------------------------------------------
"""
	demo()

Demonstrate assorted aspects of Operators.jl.
"""
function demo()
	a = g_H()(1); b = g_X()(3); c = c_Not(1,3)

	circuit = (a ⊗ b) ▷ c
	println("Circuit: ", circuit)
	println("First stage: ", circuit.steps[1])
	display(circuit(bitket("000")))
	display(matrix(circuit,3))
end

#------------------------------------------------------------------------------
"""
	test()

Test gates, composition, disjointness, grouping, and dense matrix representation.
"""
function test()
	@assert isclose(g_X()(off(3),1),bitket("100"))
	@assert isclose(g_X()(off(3),2),bitket("010"))
	@assert isclose(g_X()(off(3),3),bitket("001"))
	@assert isclose(g_Swap()(bitket("100"),1),bitket("010"))
	@assert isclose(g_Swap()(bitket("001"),2),bitket("010"))
	@assert isclose(g_Swap(1,4)(bitket("1010")),bitket("0011"))
	@assert isclose(c_Not(1,3)(bitket("100")),bitket("101"))
	@assert isclose(c_Not(3,1)(bitket("001")),bitket("101"))
	@assert isclose(c_Not0(1,3)(bitket("000")),bitket("001"))
	@assert isclose(cc_Not(1,2,3)(bitket("110")),bitket("111"))

	ψ = ket([1,2,3,4,5,6,7,8])
	@assert isclose(g_H()(g_H()(ψ,2),2),ψ)
	@assert isclose(c_Not(1,3)(c_Not(1,3)(ψ)),ψ)

	a=g_H(); b=g_X(); c=c_Not(1,3)
	ψ0=bitket("000")
	@assert isclose((a ▷ b ▷ c)(ψ0),c(b(a(ψ0))))
	@assert isclose((a ∘ b)(OFF),a(b(OFF)))
	@assert isclose((a ▷ b)(OFF),b(a(OFF)))
	@assert isclose(((a ▷ b) ▷ c)(ψ0),c(b(a(ψ0))))
	@assert matrix(a) == a.matrix
	@assert isclose(matrix(GateSequence(AbstractCircuitStep[]),2),
					Operator(Matrix{ComplexF64}(I,4,4)))

	p = g_H()(1) ⊗ g_X()(3)
	@assert p isa GateParallel
	@assert length(p.branches)==2
	@assert isclose(p(ψ0),g_X()(3)(g_H()(1)(ψ0)))
	@assert isclose((g_H() ⊗ g_X())(bitket("00")),
					g_X()(2)(g_H()(1)(bitket("00"))))
	@assert isclose(matrix(p,3)(ψ0),p(ψ0))
	@assert isclose((p ▷ c)(ψ0),c(p(ψ0)))
	@assert (p ▷ c).steps[1] isa GateParallel
	@assert (g_H()(1) ⊗ g_X()(3) ⊗ g_Z()(2)) isa GateParallel
	independent = (g_H()(1) ▷ g_Z()(1)) ⊗ (g_X()(3) ▷ g_H()(3))
	serial = g_X()(3) ▷ g_H()(3) ▷ g_H()(1) ▷ g_Z()(1)
	@assert isclose(independent(ψ0), serial(ψ0))

	overlap_rejected = false
	try
		g_H()(1) ⊗ g_X()(1)
	catch err
		err isa ArgumentError || rethrow()
		overlap_rejected = true
	end
	@assert overlap_rejected

	P = projector(OFF)
	@assert ishermitian(P) && isclose(P*P,P)

	println("Operators.test(): all checks passed")
	true
end

end # module Operators