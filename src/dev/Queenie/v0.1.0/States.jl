#==============================================================================#
# States.jl
#
# Quantum states. Built on top of Tensors.jl and designed to support the tensor-engine
# implementation used by Operators.jl.
#
# Author: Niall Palfreyman, 10/12/2026
#==============================================================================#
module States

#==============================================================================#
# Exports
#==============================================================================#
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
include("Tensors.jl")

using .Tensors

#==============================================================================#
# Helpers
#==============================================================================#
"""
	BitIndex

BitIndex is a logical vector for indexing the amplitudes of a qubit-based State; in
practice, it is either a BitVector or a Vector{Bool}. Either way, bitvec() converts it into
a BitVector for internal indexing use.
"""
const BitIndex = AbstractVector{Bool}

#------------------------------------------------------------------------------
tomatrix(v::AbstractVector) = reshape(collect(v), :, 1)
tomatrix(v::Tuple) = reshape(collect(v), 1, :)
tomatrix(m::AbstractMatrix) = Matrix(m)

#==============================================================================#
# State type
#==============================================================================#
"""
	State

Quantum state represented as either:

	ket = column matrix
	bra = row matrix

The amplitudes are always normalised.
"""
struct State <: Tensor{ComplexF64,2}
	amp::Matrix{ComplexF64}

	function State( a::AbstractArray)
		amp = tomatrix(a)
		len = length(amp)

		@assert len > 0 				"State must contain amplitudes."
		@assert len in size(amp)		"States must contain a single amplitude dimension."

		lg = log2(len)
		@assert isclose(lg, round(lg))	"Number of amplitudes must be a power of two."

		nrm = sqrt(sum(abs2, amp))
		@assert !isclose(nrm,0.0)		"State cannot be the zero vector."

		new(ComplexF64.(amp / nrm))
	end
end

#==============================================================================#
# Array interface
#==============================================================================#
Base.IndexStyle(::Type{State}) = IndexCartesian()
Base.axes(s::State) = axes(s.amp)
Base.eltype(::Type{State}) = ComplexF64
Base.length(s::State) = length(s.amp)
Base.size(s::State) = size(s.amp)
Base.lastindex(s::State) = lastindex(s.amp)
Base.getindex( s::State, i::Integer) = s.amp[i]
Base.getindex( s::State, i::Integer, j::Integer) = s.amp[i,j]

#==============================================================================#
# Constructors
#==============================================================================#
"Construct a ket-State from the given amplitudes."
ket(a) = State( reshape(a,:,1))
ket(a...) = ket(collect(a))

"Construct a random n-bit ket-State."
ket(n::Int=1) = ket( randn(ComplexF64,1<<n))

#------------------------------------------------------------------------------
"Construct a bra-State from the given amplitudes."
bra(a) = State( reshape(a,1,:))
bra(a...) = bra(collect(a))

"Construct a random n-bit bra-State."
bra(n::Int=1) = bra( randn(ComplexF64,1<<n))

#------------------------------------------------------------------------------
"Construct a basis ket indexed by the given BitIndex"
bitket( bx::BitIndex) = basis( length(bx), index(bx))
"Construct a basis ket indexed by the given String"
bitket(s::String) = bitket(bitvec(s))
"Construct a basis ket indexed by the given Integer"
bitket(i::Int) = bitket(bits(i))

#------------------------------------------------------------------------------
# Single qubit
#------------------------------------------------------------------------------
"""
	qubit( alpha::Complex, beta::Complex)

Construct a single qubit State from precisely two given amplitudes.
"""
function qubit( α::Number, β=nothing)
	if β === nothing
		β = sqrt(1.0 - α'*α)
	end

	ket([α,β])
end

#------------------------------------------------------------------------------
"""
	qubit(; alpha=nothing, beta=nothing)

Construct a single qubit State from the named amplitudes.
"""
function qubit(; alpha=nothing, beta=nothing)
	alpha === nothing && beta === nothing && error("alpha, beta or both are required.")

	if alpha === nothing
		alpha = sqrt( 1.0 - beta'*beta)
	end

	qubit(alpha,beta)
end

#------------------------------------------------------------------------------
# Basis states
#------------------------------------------------------------------------------
"""
	basis( n::Int, i::Int)

Construct an n-qubit basis State in the i-th amplitude. That is, the State is |0...010...0>,
where the 1 is in the i-th position.
"""
function basis( n::Int, i::Int)
	dim = 1 << n

	@assert n >= 1		"Number of qubits must be positive."
	@assert i in 1:dim	"Basis index must be in 1:$(dim)."

	ψ = zeros(ComplexF64, dim)
	ψ[i] = 1

	ket(ψ)
end

#------------------------------------------------------------------------------
"""
	basis( n::Int)

Construct a random n-qubit basis State.
"""
basis(n::Int=1) = basis( n, rand(1:(1<<n)))

#------------------------------------------------------------------------------
"n-qubit OFF state |0...0⟩."
off(n::Int=1) = basis(n,1)

"n-qubit ON state |1...1⟩."
on(n::Int=1) = basis( n, 1<<n)

const OFF = off(1)
const ON  = on(1)

#------------------------------------------------------------------------------
# State properties
#------------------------------------------------------------------------------
isket(s::State) = size(s.amp,2) == 1
isbra(s::State) = size(s.amp,1) == 1 && size(s.amp,2) > 1

#------------------------------------------------------------------------------
"""
	nbits( stt::State)

Return number of qubits in this state.
"""
nbits(s::State) = Int(round(log2(length(s))))

#------------------------------------------------------------------------------
# Tensor-engine support (see Operators.jl)
#------------------------------------------------------------------------------
"""
	amps(s::State)

Flat vector view of amplitudes.
"""
amps( s::State) = vec(s.amp)

#------------------------------------------------------------------------------
"""
	tuple2view( s::State)

Tensor (2,2,2,2,...) view of amplitudes. No copy is made.
"""
function tuple2view( s::State)
	reshape( amps(s), ntuple( _ -> 2, nbits(s) ))
end

#------------------------------------------------------------------------------
"""
Reconstruct a ket-state from a tensor.
"""
function stateview( T::AbstractArray)
	ket( reshape( ComplexF64.(T), :))
end

#------------------------------------------------------------------------------
# Tensor product
#------------------------------------------------------------------------------
Base.kron( s1::State, s2::State) = State( kron( s1.amp, s2.amp))

#------------------------------------------------------------------------------
# State operations
#------------------------------------------------------------------------------
"Matrix product of two states"
function Base.:*( s1::State, s2::State)
	@assert isket(s1) ⊻ isket(s2)	"Cannot multiply ket×ket or bra×bra."
	@assert length(s1)==length(s2)	"States must have equal dimensions."

	s1.amp * s2.amp
end

#------------------------------------------------------------------------------
"Multiplication of a State by a Number"
Base.:*( z::Number, s::State) = State( z .* s.amp)

#------------------------------------------------------------------------------
"Division of a State by a Number"
Base.:/( s::State, z::Number) = State( s.amp ./ z)

#------------------------------------------------------------------------------
"Addition of two States"
Base.:+( s1::State, s2::State) = State( s1.amp .+ s2.amp)

#------------------------------------------------------------------------------
"Subtraction of one State from another"
Base.:-( s1::State, s2::State) = State( s1.amp .- s2.amp)

#------------------------------------------------------------------------------
"Adkjoint of a State"
Base.adjoint(s::State) = State( collect( s.amp'))

#------------------------------------------------------------------------------
# State accessors
#------------------------------------------------------------------------------
"Density matrix of a State"
density( s::State) = isket(s) ? s*s' : s'*s

#------------------------------------------------------------------------------
"Probability of an amplitude"
prob( amp, digits::Int=6) = round( abs2(amp), digits=digits)

#------------------------------------------------------------------------------
"Phase of an amplitude"
phase( amp, digits::Int=6) = round( angle(amp), digits=digits)

#------------------------------------------------------------------------------
"State amplitudes in decreasing order of probability"
proborder( s::State) = sortperm( amps(s), by=abs2, rev=true)

#------------------------------------------------------------------------------
# Bit utilities
#------------------------------------------------------------------------------
"Convert a BitIndex to a BitVector"
bitvec( bx::BitIndex) = BitVector(bx)

#------------------------------------------------------------------------------
"Convert a string to a BitVector"
bitvec( sx::String) = BitVector( c=='1' for c in sx)

#------------------------------------------------------------------------------
"Compute a hi2lo binary representation of the decimal value n with at least nbits."
function bits( n::Int, nbits::Int=2)
	n -= 1

	BitVector( reverse(
		digits( n, base=2, pad=max( nbits, ndigits( max(n,0), base=2)))
	))
end

#------------------------------------------------------------------------------
"Decimal array index representation of a BitIndex."
function index( bx::BitIndex)
	1 + sum(
		Int(b) << (length(bx)-i) for (i,b) in enumerate(bx)
	)
end

"Decimal array index representation of a String."
index( s::String) = index(bitvec(s))

#------------------------------------------------------------------------------
"Convert a BitIndex to a String representation of the indexed State"
function bix2str( bx::BitIndex)
	"|" * string(index(bx)) * ":" * join(Int.(bx)) * "⟩"
end
bix2str( bx::Bool...) = bix2str(BitVector(bx))

#------------------------------------------------------------------------------
# Display mthods
#------------------------------------------------------------------------------
"""
	Base.string( s::State)

String representation of a State.
"""
function Base.string( s::State)
	(isket(s) ? "ket" : "bra") * "-State{" * string(nbits(s)) * "} " *
		@invoke Base.string( s::Tensor)
end
"Convert State to a String"
Base.String(s::State) = string(s)

#------------------------------------------------------------------------------
"Display the given State compactly."
function Base.show( io::IO, s::State)
	print( io, string(s))
end

"Display the given State in verbose form."
function Base.show( io::IO, ::MIME"text/plain", s::State)
	println( io, nbits(s), "-qubit ", (isket(s) ? "ket" : "bra"), " state:")
	for bx in (bits(i,nbits(s)) for i in 1:length(s) )
		a = s[index(bx)]
		println( io, bix2str(bx),
			" : ", format_complex(a),
			" : prob=", format_complex(prob(a)),
			" : phase=", format_complex(phase(a))
		)
	end
end

#-----------------------------------------------------------------------------------------
"""
	demo()

Demonstrate how to use a variety of State constructors and the display() method.
"""
function demo()
#	stt1 = bitket("110")
	stt1 = ket(3)
	stt2 = ON ⊗ ON ⊗ OFF

	println("Are these two states approximately equal?")
	println( "stt1 ≡ ket(1,0,1) = ", stt1)
	println( "stt2 ≡ ON ⊗  OFF ⊗  ON = ", stt2)
	println( isclose(stt1,stt2) ? "Yes:" : "No:")
	display(stt1)
	println( "... and here is the tuple2view of stt1:")
	display( format_complex.(tuple2view(stt1)))
end

end # module States