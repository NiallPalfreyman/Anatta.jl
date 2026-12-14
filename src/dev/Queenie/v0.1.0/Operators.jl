#==============================================================================#
# Operators.jl
#
# Minimal tensor-engine implementation.
#
# Supports:
#   Operator
#   Single-qubit gates
#   Arbitrary gate placement
#
# Author: Niall Palfreyman, 10/12/2026
#==============================================================================#
module Operators

#------------------------------------------------------------------------------
# Exports
#------------------------------------------------------------------------------
export	Operator,
		nbits, trace,
		g_Id, g_X, g_Y, g_Z, s_x, s_y, s_z, g_H,
		g_Rx, g_Ry, g_Rz

# Re-export States:
export	State, ket, bra, qubit, basis, bitket, isket, isbra,
		off, on, OFF, ON,
		nbits, prob, phase, proborder, bits, amps,
		bix2str, index, tuple2view, stateview

# Re-export Tensors:
export	Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
		ishermitian, isunitary, ispermutation

#------------------------------------------------------------------------------
# Dependencies
#------------------------------------------------------------------------------
include("States.jl")

using .States
import .States: nbits
using LinearAlgebra

#------------------------------------------------------------------------------
# Operator
#------------------------------------------------------------------------------
struct Operator <: Tensor{ComplexF64,2}
	matrix::Matrix{ComplexF64}

	function Operator( M::AbstractMatrix )
		n, m = size(M)

		n == m || throw( ArgumentError( "Operator must be square."))

		lg = log2(n)
		isclose(lg,round(lg)) ||
			throw( ArgumentError( "Operator dimension must be a power of two."))

		new( ComplexF64.(M))
	end
end

#------------------------------------------------------------------------------
# AbstractArray interface
#------------------------------------------------------------------------------
Base.IndexStyle(::Type{Operator}) = IndexCartesian()
Base.axes(op::Operator) = axes(op.matrix)
Base.eltype(::Type{Operator}) = ComplexF64
Base.length(op::Operator) = length(op.matrix)
Base.size(op::Operator) = size(op.matrix)
Base.getindex( op::Operator, i::Integer, j::Integer) = op.matrix[i,j]

#------------------------------------------------------------------------------
# Operator properties
#------------------------------------------------------------------------------
"""
	nbits( op::Operator)

Return number of qubits on which the Operator op operates.
"""
function nbits( op::Operator)
	Int(round(log2(size(op.matrix,1))))
end

#------------------------------------------------------------------------------
"""
	Base.adjoint( op::Operator)

Return adjoint of the Operator.
"""
function Base.adjoint( op::Operator)
	Operator(Matrix(adjoint(op.matrix)))
end

#------------------------------------------------------------------------------
"""
	ishermitian( op::Operator)

Check whether the Operator op is hermitian. Hermitian operators implement the
Measurement of States, yielding only Real eigenvalues.
"""
ishermitian( op::Operator) = Tensors.ishermitian( op.matrix)

#------------------------------------------------------------------------------
"""
	isunitary( op::Operator)

Check whether the Operator op is unitary. Unitary operators implement the
Dynamics of States.
"""
isunitary( op::Operator) = Tensors.isunitary( op.matrix)

#------------------------------------------------------------------------------
"""
	trace( op::Operator)

Trace of the Operator op.
"""
trace(op::Operator) = tr(op.matrix)

#------------------------------------------------------------------------------
# Tensor engine
#------------------------------------------------------------------------------
"""
	_apply_gate( ψ::State, G::Matrix{ComplexF64}, targets::Vector{Int})

Apply the gate matrix G to the State ψ on the qubits specified by targets. This method
is used internally by the Operator call method; it handles the tuple2 reshaping and
permutation to apply the gate correctly to the specified qubits in the State. The
targets vector must contain unique indices, but is not yet used in this implementation.
"""
function _apply_gate( ψ::State, G::Matrix{ComplexF64}, targets::Vector{Int})
	nqb = nbits(ψ)
	k = length(targets)

	@assert all( t -> 1 <= t <= nqb, targets)		# Ensure targets are valid qubit indices
	@assert length(unique(targets)) == k			# Ensure targets are unique

	tuple2 = tuple2view(ψ)							# Fold State into (2,2,...) tuple2 form
    rest = filter( i->!(i in targets), 1:nqb)		# Identify remaining non-target qubits
    perm = (targets..., rest...)					# Permutation that moves targets to the front

	tuple2_perm = PermutedDimsArray( tuple2, perm)	# Permute target qubits to front of tuple2
	oldshape = size(tuple2_perm)					# Store old shape for restoring later
	M = reshape( tuple2_perm, 1 << k, :)			# Reshape to 2^k x 2^(n-k) for gate application

	Mnew = G * M									# Apply gate matrix G to the first k qubits
	tuple2_new = reshape( Mnew, oldshape)			# Reshape back to original permuted shape
	tuple2_rtn = PermutedDimsArray( tuple2_new, invperm(perm))	# Inverse permute to original order

	stateview( tuple2_rtn)							# Convert back to State type and return
end

#-----------------------------------------------------------------------------------------
"""
	rotation( axis::Vector, θ::Real)

Construct a single-qubit rotation through an angle θ about the given ocoordinate axis.
"""
function rotation( ax::Vector, θ::Real)
	@assert( length(ax)==3 && all(isa.(ax,Real)) && isclose(sum(abs2.(ax)),1),
		"Rotation axis must be a real, 3-dimensional unit vector"
	)
	Operator( cos(θ/2)*g_Id() - im*sin(θ/2) * ax' * [s_x,s_y,s_z])
end

#------------------------------------------------------------------------------
# Gate application
#------------------------------------------------------------------------------
"""
	(op::Operator)( ψ::State, qbx::Int=1)

Apply the Operator op to the State ψ at the qbx-th bit. Note that op is applied to ψ, and so
cannot address more bits than are available in ψ: nbits(op) <= nbits(ψ). The argument qbx
specifies the starting qubit index (1-based) for the application of the operator.
"""
function (op::Operator)( ψ::State, qbx::Int = 1)
	width = nbits(op)
	targets = collect(qbx:qbx+width-1)

	@assert maximum(targets) <= nbits(ψ)

	_apply_gate( ψ, op.matrix, targets)
end

#------------------------------------------------------------------------------
# Operator algebra
#------------------------------------------------------------------------------
"Sequential application of two Operators."
Base.:*( op1::Operator, op2::Operator) = Operator(op1.matrix * op2.matrix)

"Scale an Operator by a complex number."
Base.:*( z::Number, op::Operator) = Operator(z .* op.matrix)

"Addition of two Operators."
Base.:+( op1::Operator, op2::Operator) = Operator(op1.matrix + op2.matrix)

"Difference of two Operators."
Base.:-( op1::Operator, op2::Operator) = Operator( op1.matrix - op2.matrix)

#==============================================================================#
# Gates galore ...
#------------------------------------------------------------------------------
"Iddentity gate for a single qubit."
function g_Id()
	Operator( Matrix{ComplexF64}( I, 2, 2))
end

#------------------------------------------------------------------------------
"Pauli X-gate for a single qubit."
function g_X()
	Operator( [0 1; 1 0])
end
const s_x = g_X()

#------------------------------------------------------------------------------
"Pauli Y-gate for a single qubit."
function g_Y()
	Operator( [0 -im; im 0])
end
const s_y = g_Y()

#------------------------------------------------------------------------------
"Pauli Z-gate for a single qubit."
function g_Z()
	Operator( [1 0; 0 -1])
end
const s_z = g_Z()

#------------------------------------------------------------------------------
"Hadamard gate for a single qubit."
function g_H()
	Operator( [1  1; 1 -1] ./ sqrt(2))
end

#------------------------------------------------------------------------------
"Anticlockwise rotation about the X-axis by angle θ (in radians)."
function g_Rx( θ::Real=π/2)
	rotation([1,0,0], θ)
end

#------------------------------------------------------------------------------
"Anticlockwise rotation about the y-axis by angle θ (in radians)."
function g_Ry( θ::Real=π/2)
	rotation([0,1,0], θ)
end

#------------------------------------------------------------------------------
"Anticlockwise rotation about the z-axis by angle θ (in radians)."
function g_Rz( θ::Real=π/2)
	rotation([0,0,1], θ)
end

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

#------------------------------------------------------------------------------
"""
	Base.show( io::IO, ::MIME"text/plain", op::Operator)

Display the Operator op in verbose format.
"""
function Base.show( io::IO, ::MIME"text/plain", op::Operator)
	print( io, nbits(op), "-qubit Operator: ")
	@invoke Base.show( io, MIME("text/plain"), op::Tensor)
end

#========================================================================================#
"""
	demo()

Demonstrate correctness of single-bit Operators at arbitrary bit locations.
"""
function demo()
	ψ = off(3)

	println( "ψ = ", ψ)
	println()
	println( "g_X()(ψ,1) = ", g_X()(ψ,1))
	println( "Is this close to ", bitket("100"), "? ", isclose(g_X()(ψ,1), bitket("100")))
	println()
	println( "g_X()(ψ,2) = ", g_X()(ψ,2))
	println( "Is this close to ", bitket("010"), "? ", isclose(g_X()(ψ,2), bitket("010")))
	println()
	println( "g_X()(ψ,3) = ", g_X()(ψ,3))
	println( "Is this close to ", bitket("001"), "? ", isclose(g_X()(ψ,3), bitket("001")))
	println()
	println( "g_H()(g_H()(ψ,3),3) = ", g_H()(g_H()(ψ,3),3))
	println( "Is this close to ψ? ", isclose(g_H()(g_H()(ψ,3),3), ψ))
end

end # module Operators