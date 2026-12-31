#==============================================================================#
# States.jl - Quantum state vectors and basis-index conversions for Queenie
# Depends only on the standalone Tensors.jl in the same directory. Supports the
# tensor-engine implementation required to apply Operators with realistic
# computational complexity.
#
# Author: Niall Palfreyman, 12/12/2026
#==============================================================================#
module States

using LinearAlgebra: norm, tr, Hermitian, eigvals, I
include("Tensors.jl")
using .Tensors
import .Tensors: pretty

export	State, DensityState, ket, bra, qubit, basis, bitket, off, on, OFF, ON,
	UP, DOWN, isket, isbra, nbits, amps, normalise, normalise!, isnormalised,
	density, mixture, purity, partialtrace, probability, phase, proborder,
	bitindex, bitstring, decindex, basislabel, tensorview, statefromtensor
export	Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty,
	ishermitian, isunitary, ispermutation

const BitIndex = AbstractVector{Bool}

#==============================================================================#
# Basis indexing: Julia's 1-based amplitude index; leftmost bit is the MSB.
#==============================================================================#
"""bitindex(i, n): represent 1-based decimal index i as n bits, MSB first."""
function bitindex(i::Integer, n::Integer)
	n >= 1 || throw(ArgumentError("Bit width must be positive"))
	1 <= i <= (big(1) << n) || throw(ArgumentError("Index does not fit in $n bits"))
	BitVector(reverse(digits(big(i) - 1, base=2, pad=Int(n))))
end

"""bitindex(s): parse a nonempty string of 0 and 1 characters."""
function bitindex(s::AbstractString)
	!isempty(s) || throw(ArgumentError("Binary string cannot be empty"))
	all(c -> c == '0' || c == '1', s) ||
		throw(ArgumentError("Binary string must contain only 0 and 1"))
	BitVector([c == '1' for c in s])
end
bitindex(b::BitIndex) = BitVector(b)

#------------------------------------------------------------------------------#
"""bitstring: render bits, or a 1-based index with an explicit width."""
bitstring(b::BitIndex) = join(Int.(b))
bitstring(s::AbstractString) = bitstring(bitindex(s))
bitstring(i::Integer, n::Integer) = bitstring(bitindex(i, n))

#------------------------------------------------------------------------------#
"""decindex: convert bits to their Julia 1-based decimal amplitude index."""
function decindex(b::BitIndex)
	!isempty(b) || throw(ArgumentError("Bit vector cannot be empty"))
	value = big(0)
	for digit in b
		value = (value << 1) + Int(digit)
	end
	result = value + 1
	result <= typemax(Int) || throw(ArgumentError("Bit index exceeds Int range"))
	Int(result)
end
decindex(s::AbstractString) = decindex(bitindex(s))

#------------------------------------------------------------------------------#
"""basislabel: format |decimal:binary⟩ with a 1-based decimal index."""
basislabel(b::BitIndex) = "|$(decindex(b)):$(bitstring(b))⟩"
basislabel(s::AbstractString) = basislabel(bitindex(s))
basislabel(i::Integer, n::Integer) = basislabel(bitindex(i, n))

#==============================================================================#
# State: a complex row or column vector. Construction NEVER normalises.
#==============================================================================#
struct State <: Tensor{ComplexF64,2}
	amp::Matrix{ComplexF64}

	function State(a::AbstractArray)
		ndims(a) in (1, 2) || throw(ArgumentError("Expected a vector or matrix"))
		m = ndims(a) == 1 ? reshape(collect(a), :, 1) : Matrix(a)
		len = length(m)
		len >= 2 && ispow2(len) ||
			throw(ArgumentError("Number of amplitudes must be 2^n, n >= 1"))
		len in size(m) || throw(ArgumentError("Expected a row or column vector"))
		new(ComplexF64.(m))
	end
end

#------------------------------------------------------------------------------#
Base.IndexStyle(::Type{State}) = IndexCartesian()
Base.size(s::State) = size(s.amp)
Base.axes(s::State) = axes(s.amp)
Base.length(s::State) = length(s.amp)
Base.setindex!(s::State, value, i::Integer) = (s.amp[i] = value)
Base.setindex!(s::State, value, i::Integer, j::Integer) = (s.amp[i, j] = value)

#------------------------------------------------------------------------------#
function Base.getindex(s::State, b::BitIndex)
	length(b) == nbits(s) || throw(DimensionMismatch("Expected $(nbits(s)) bits"))
	s[decindex(b)]
end
Base.getindex(s::State, i::Integer) = s.amp[i]
Base.getindex(s::State, i::Integer, j::Integer) = s.amp[i, j]
Base.getindex(s::State, b::AbstractString) = s[bitindex(b)]

#------------------------------------------------------------------------------#
nbits(s::State) = trailing_zeros(length(s))
isket(s::State) = size(s, 2) == 1
isbra(s::State) = size(s, 1) == 1 && size(s, 2) > 1
amps(s::State) = vec(s.amp)

#==============================================================================#
# Constructors: integer ket(n) and bra(n) construct random n-qubit vectors.
#==============================================================================#
ket(a::AbstractArray) = State(reshape(collect(a), :, 1))
ket(a::Tuple) = ket(collect(a))
ket(a::Number, b::Number, rest::Number...) = ket([a, b, rest...])
function ket(n::Int=1)
	n >= 1 || throw(ArgumentError("Number of qubits must be positive"))
	normalise(ket(randn(ComplexF64, 1 << n)))
end

#------------------------------------------------------------------------------#
bra(a::AbstractArray) = State(reshape(collect(a), 1, :))
bra(a::Tuple) = bra(collect(a))
bra(a::Number, b::Number, rest::Number...) = bra([a, b, rest...])
function bra(n::Int=1)
	n >= 1 || throw(ArgumentError("Number of qubits must be positive"))
	normalise(bra(randn(ComplexF64, 1 << n)))
end

#------------------------------------------------------------------------------#
function qubit(alpha::Number, beta=nothing)
	if beta === nothing
		p = abs2(alpha)
		p <= 1 || throw(ArgumentError("abs2(alpha) must be <= 1"))
		beta = sqrt(max(0.0, 1.0 - p))
	end
	ket([alpha, beta])
end
function qubit(; alpha=nothing, beta=nothing, α=nothing, β=nothing)
	alpha === nothing && (alpha = α)
	beta === nothing && (beta = β)
	alpha === nothing && beta === nothing &&
		throw(ArgumentError("Specify alpha or beta"))
	if alpha === nothing
		prb = abs2(beta)
		prb <= 1 || throw(ArgumentError("abs2(beta) must be <= 1"))
		alpha = sqrt(max(0.0, 1.0 - prb))
	end
	qubit(alpha, beta)
end

#------------------------------------------------------------------------------#
function basis(n::Int, i::Integer)
	n >= 1 || throw(ArgumentError("Number of qubits must be positive"))
	1 <= i <= (big(1) << n) || throw(ArgumentError("Invalid basis index"))
	data = zeros(ComplexF64, 1 << n)
	data[Int(i)] = 1
	ket(data)
end
function basis(n::Int=1)
	n >= 1 || throw(ArgumentError("Number of qubits must be positive"))
	basis(n, rand(1:(1 << n)))
end

#------------------------------------------------------------------------------#
off( n::Int=1)	= basis(n, 1)			# n-bit OFF state
on( n::Int=1)	= basis(n, 1 << n)		# n-bit ON state
const OFF		= off(1)				# 1-bit OFF state
const UP		= OFF					# Stern-Gerlach spin +z
const ON		= on(1)					# 1-bit ON state
const DOWN		= ON					# Stern-Gerlach spin -z

#------------------------------------------------------------------------------#
bitket(b::BitIndex) = basis(length(b), decindex(b))
bitket(s::AbstractString) = bitket(bitindex(s))
bitket(i::Integer, n::Integer) = basis(Int(n), i)

#==============================================================================#
# Explicit normalisation. Zero states are permitted but cannot be normalised.
#==============================================================================#
function normalise!(s::State)
	magnitude = norm(s.amp)
	isfinite(magnitude) && magnitude > 0 ||
		throw(ArgumentError("Cannot normalise a zero or non-finite State"))
	s.amp ./= magnitude
	s
end
normalise(s::State) = normalise!(State(s.amp))
isnormalised(s::State; tol::Real=1e-10)=
	isapprox(sum(abs2,s.amp),1;atol=tol,rtol=0)

"""probability(s::State,i::Integer) Return probability of i-th amplitude."""
function probability( s::State, i::Integer)
	isket(s) || throw(ArgumentError("Measurement requires a ket"))
	total=sum(abs2,s.amp)
	isfinite(total) && total>0 || throw(ArgumentError("Cannot measure zero/non-finite State"))
	abs2(s[i])/total
end
function probability( s::State, b::BitIndex)
	length(b)==nbits(s) || throw(DimensionMismatch("Wrong bit width"))
	probability(s,decindex(b))
end
probability( s::State, b::AbstractString)=probability(s,bitindex(b))

#==============================================================================#
# Tensor engine: qubit 1 is axis 1, the most significant bit.
#==============================================================================#
"""
	tensorview(s::State)
	
Return (2,2,...) view of amplitudes. Tensor axis 1 is qubit 1 (MSB). No amplitude copy.
"""
function tensorview(s::State)
	n = nbits(s)
	PermutedDimsArray(reshape(amps(s), ntuple(_ -> 2, n)), reverse(1:n))
end

#------------------------------------------------------------------------------#
"""statefromtensor(t): convert an MSB-first (2,2,...) tensor to a ket."""
function statefromtensor(t::AbstractArray)
	n = ndims(t)
	n >= 1 && all(==(2), size(t)) ||
		throw(DimensionMismatch("Expected a tensor of size (2,2,...)"))

	reordered = PermutedDimsArray(t, reverse(1:n))
	
	ket(vec(ComplexF64.(reordered)))
end

#==============================================================================#
# Vector-space algebra. Do not normalise arithmetic results implicitly.
#==============================================================================#
function _matching(a::State, b::State)
	size(a) == size(b) || throw(DimensionMismatch("State shapes differ"))
end
Base.:+(a::State, b::State) = (_matching(a,b); State(a.amp + b.amp))
Base.:-(a::State, b::State) = (_matching(a,b); State(a.amp - b.amp))
Base.:-(a::State) = State(-a.amp)
Base.:*(z::Number, s::State) = State(z .* s.amp)
Base.:*(s::State, z::Number) = z * s
Base.:/(s::State, z::Number) = State(s.amp ./ z)

function Base.:*(a::State, b::State)
	(isbra(a) && isket(b) || isket(a) && isbra(b)) ||
		throw(ArgumentError("Expected bra*ket or ket*bra"))
	length(a) == length(b) || throw(DimensionMismatch("State widths differ"))
	product = a.amp * b.amp
	size(product) == (1,1) ? product[1,1] : product
end
Base.adjoint(s::State) = State(Matrix(adjoint(s.amp)))
Base.kron(a::State, b::State) = State(kron(a.amp, b.amp))

#------------------------------------------------------------------------------#
"""
	density(s)
	
Unnormalised pure-state outer product |s⟩⟨s|. DensityState(s) produces unit-trace version.
"""
density(s::State) = isket(s) ? s * s' : s' * s
phase(a::Number, digits::Int=6) = round(angle(a), digits=digits)
proborder(s::State) = sortperm(amps(s), by=abs2, rev=true)

#==============================================================================#
# DesnsityState: Density representation of a possibly mixed state.
#==============================================================================#
"A physical density state has trace one, is Hermitian and positive semi-definite."
struct DensityState <: Tensor{ComplexF64,2}
	matrix::Matrix{ComplexF64}

	function DensityState( M::AbstractMatrix; tol::Real=1e-10)
		n,m = size(M)
		n==m && n>=2 && ispow2(n) ||
			throw(ArgumentError("Density matrix must be square, dimension 2^n"))

		ρ = ComplexF64.(M)
		all(z->isfinite(real(z))&&isfinite(imag(z)),ρ) ||
			throw(ArgumentError("Density matrix must be finite"))
		isapprox( ρ, ρ'; atol=tol, rtol=0) ||
			throw(ArgumentError("Density matrix must be Hermitian"))
		isapprox( tr(ρ), 1; atol=tol, rtol=0) ||
			throw(ArgumentError("Density matrix must have unit trace"))
		minimum( eigvals(Hermitian((ρ+ρ')/2))) >= -tol ||
			throw(ArgumentError("Density matrix must be positive semidefinite"))
		
		new(ρ)
	end
end

#------------------------------------------------------------------------------#
Base.IndexStyle(::Type{DensityState}) = IndexCartesian()
Base.size(ρ::DensityState) = size(ρ.matrix)
Base.axes(ρ::DensityState) = axes(ρ.matrix)
Base.getindex(ρ::DensityState,i::Integer,j::Integer) = ρ.matrix[i,j]
nbits(ρ::DensityState) = trailing_zeros(size(ρ,1))

#------------------------------------------------------------------------------#
function DensityState( s::State)
	isket(s) || throw(ArgumentError("DensityState requires a ket"))
	v = amps(s)
	total = sum(abs2,v)
	isfinite(total) && total > 0 ||
		throw(ArgumentError("Cannot construct DensityState from zero/non-finite State"))
	DensityState(v*v'/total)
end

#------------------------------------------------------------------------------#
function mixture( states::AbstractVector{<:State}, weights::AbstractVector{<:Real})
	!isempty(states) && length(states) == length(weights) ||
		throw(ArgumentError("States and weights must have equal nonzero lengths"))
	all(isket,states) || throw(ArgumentError("Mixture requires kets"))

	d=length(first(states))
	all(s->length(s)==d,states) || throw(DimensionMismatch("State widths differ"))
	all(p->isfinite(p)&&p>=0,weights) ||
		throw(ArgumentError("Weights must be finite and nonnegative"))

	weights = weights / sum(weights)					# Ensure weights add up to 1!
	Rho = zeros(ComplexF64,d,d)
	for (stt,wt) in zip(states,weights)
		wt == 0 && continue
		Rho .+= wt .* DensityState(stt).matrix
	end
	DensityState(Rho)
end

purity( ρ::DensityState) = real( tr(ρ.matrix*ρ.matrix))

#==============================================================================#
# Partial traces: reduce a density operator by discarding selected qubits.
# Qubit 1 is the most significant bit.
#------------------------------------------------------------------------------#
"""
    partialtrace(ρ::DensityState, qubit::Integer)

Trace out one qubit, returning the reduced DensityState. Qubits are numbered from 1
(most significant) to n. If the final qubit is traced out, return the scalar trace.

Example:
    ψ = normalise(OFF ⊗ OFF + ON ⊗ ON)
    ρ = DensityState(ψ)
    partialtrace(ρ, 2)   # Maximally mixed single-qubit state
"""
function partialtrace( ρ::DensityState, qubit::Integer)
    n = nbits(ρ)
    1 <= qubit <= n ||
        throw(ArgumentError("Qubit must be between 1 and $n"))

    n == 1 && return real(tr(ρ.matrix))

    
    mask = 1 << (n-qubit)					# Bit corresponding to qubit being discarded.
    d = 1 << (n - 1)						# Dimension of the reduced density matrix.
    result = zeros(ComplexF64, d, d)

    function expand(i)						# Insert zero bit at discarded qubit's position, thus
        lower = i & (mask - 1)				# mapping each reduced basis index to original system
        upper = (i & ~(mask - 1)) << 1
        upper | lower
    end

    for j in 0:d-1, i in 0:d-1				# Sum over the two possible values of discarded qubit.
        row = expand(i)
        col = expand(j)

        result[i+1, j+1] = ρ[row+1, col+1] + ρ[(row | mask)+1, (col | mask)+1]
    end

    DensityState(result)
end

#------------------------------------------------------------------------------#
"""
    partialtrace(ρ::DensityState, qubits::AbstractVector{<:Integer})

Trace out several qubits simultaneously. Qubit indices refer to the original system,
irrespective of their order. Tracing out all qubits returns the scalar trace.

Example:
    partialtrace(ρ, [2, 3])  # Retain only qubit 1
"""
function partialtrace(ρ::DensityState, qubits::AbstractVector{<:Integer})
    n = nbits(ρ)

    all(q -> 1 <= q <= n, qubits) || throw(ArgumentError("Qubit indices must be between 1 and $n"))
    length(unique(qubits)) == length(qubits) || throw(ArgumentError("Duplicate qubit indices"))

    isempty(qubits) && return DensityState(ρ.matrix)

    # Descending order preserves the indices of qubits that still need discarding:
    result = ρ
    for q in sort(collect(qubits), rev=true)
        result = partialtrace( result, q)
    end

    result
end

#==============================================================================#
# Display methods
#==============================================================================#
function Base.string( s::State)
	"$(isket(s) ? "ket" : "bra")-State{$(nbits(s))} "*string(format_complex.(s.amp))
end

#------------------------------------------------------------------------------#
function Base.show( io::IO, ::MIME"text/plain", s::State)
	println( io, "$(nbits(s))-qubit ", isket(s) ? "ket" : "bra"," state:")
	for i in 1:length(s)
		a = s[i]
		println( io, basislabel(i,nbits(s)), " : ", rpad( format_complex(a), 12),
			" : weight=", rpad( format_complex(abs2(a)), 6),
			" : phase=", format_complex(angle(a))
		)
	end
end

Base.show( io::IO, s::State) = print(io,string(s))

#------------------------------------------------------------------------------#
function Base.show( io::IO, ::MIME"text/plain", ρ::DensityState)
	println( io, "$(nbits(ρ))-qubit DensityState:")
	@invoke Base.show( io, MIME("text/plain"), ρ::Tensor)
end

Base.show( io::IO, ρ::DensityState) =
	print( io,"DensityState{$(nbits(ρ))} ", format_complex.(ρ.matrix))

#==============================================================================#
# Demonstration code and Embedded tests ??? Use pretty display of tensors
#==============================================================================#
"Example demo for the distinction between pure and mixed states."
function demo()
	println( "A few important distinctions: Pure, Mixed, Density and Entangled states! 8-O")
	println( "----------------------------------------------------------------------------")

	a, b = (0.6,0.8)
	ψ = normalise(a*OFF + b*ON)
	println( "Suppose ψ is a Pure superposition $a|0> + $b|1> of the single-qubit basis states ",
		"|0> (OFF) and |1> (ON):")
	display(ψ)
	println( "ψ describes a qubit whose state is physically Both OFF And ON! Since ψ contains ",
		"complex amplitudes, the")
	println( "probability of measuring OFF or ON will vary according to interference between ",
		"the phases of the two")
	println( "amplitudes of OFF and ON. Here, $a and $b are both real amplitudes, so are IN phase ",
		"and so can interfere.")
	println()
	
	ρ = DensityState(ψ)
	println( "We can see this by looking at the Density matrix of ψ: ρ = DensityState(ψ) == |ψ><ψ| ==")
	display(ρ)
	println( "Let's break this down. ρ looks like four numbers, but the diagonal elements are ",
		"probabilities and so must")
	println( "sum to 1: $(format_complex(ρ[1,1])) = 1.0 - $(format_complex(ρ[2,2])). ",
		"Also, since ρ is Hermitian, the off-diagonal elements are complex conjugates")
	println( "of each other, so Im(ρ[1,2]) = -Im(ρ[2,1]). The diagonal entry ρ[1,1] is the ",
		"probability of measuring")
	println( "the basis state |0>; ρ[2,2] is the probability of measuring the basis state |1>. ",
		"ρ[1,2]==$(format_complex(ρ[1,2])) is")
	println( "the Coherence of the state ψ: it states that there is a phase-relationship ",
		"between the two amplitudes $a and $b.")
	println( "If ρ[1,2] were zero, there would be no phase relationship or possibility of ",
		"interference between them.")
	println()

	a, b = (0.6,0.8im)
	ψ = normalise(a*OFF + b*ON)
	println( "Now let's try a different phase relation: ψ = $a|0> + $(format_complex(b))|1>:")
	display(ψ)
	println( "Again, ψ describes a state that is Both OFF (|0>) And ON (|1>), but this time there ",
		"is a phase difference of π/2")
	println( "between the complex amplitudes $a and $(format_complex(b)). Since this is a fixed ",
		"phase relationship, the amplitudes can")
	println( "interfere, and ψ is again coherent. As before, we see this in the Density matrix: ",
		"ρ = DensityState(ψ) == |ψ><ψ| ==")

	ρ = DensityState(ψ)
	display(ρ)
	println( "Again, the trace of the DensityState is the sum (1.0) of two probabilities, but ",
		"this time, the coherence")
	println( "ρ[1,2]==$(format_complex(ρ[1,2])) is imaginary, indicating that the phase ",
		"difference is π/2.")
	println()

	a, b = (1,0)
	ψ = normalise(a*OFF + b*ON)
	println( "Now let's look at a completely incoherent state: ψ = $a|0> + $b|1>:")
	display(ψ)
	println( "Now, ψ contains no superposition at all, there is no coherence between measurements. ",
		"We see this in the density matrix:")
	ρ = DensityState(ψ)
	display(ρ)
	println( "Here, the coherence ρ[1,2]==$(ρ[1,2]) is zero, indicating that no interference ",
		"is possible.")
	println()

	a, b = (0.36,0.64)
	ρ = mixture( [OFF,ON], [a,b])
	println( "Mixed state are also incoherent: let ρ = mixture([OFF,ON],[$a,$b]):")
	display(ρ)
	println( "Again, the zero entry ρ[1,2] indicates that this state is incoherent - there is ",
		"no coherence or possibility")
	println( "of interference between measurement values. Indeed, mixed states cannot even be ",
		"expressed in terms of a")
	println( "single, pure state ψ, but we must write them as a linear combination of pure ",
		"DensityStates. Mixed states")
	println( "represent a weighted ignorance of pure states: there is no coherence, so the ",
		"qubit is definitely in")
	println( "one particular state |0> or |1> - it's just that we haven't yet measured it!")

	ψ = normalise(OFF ⊗ OFF + ON ⊗ ON)
	ρ = DensityState(ψ)

	println()
	println( "Finally, a Bell state is maximally entangled in the sense that its bits are either")
	println( "all ON or all OFF, yet which of these cases we observe, is completely undefined:")
	display(ψ)
	println( "This Bell state has full purity Re(tr(ρ^2)) == $(purity(ρ)):")
	display(ρ)

	ρ1 = partialtrace(ρ, 2)
	println("However, the reduced state of qubit 1 has purity $(purity(ρ1)):")
	display(ρ1)

	ρ2 = partialtrace(ρ, 1)
	println("... and the reduced state of qubit 2 has purity $(purity(ρ2)):")
	display(ρ2)

	println( "Notice how the complete system possesses a definite pure state, yet neither of its")
	println( "individual constituent qubits is in a pure state. This reduction does not disturb")
	println( "the system physically - it simply describes what can be predicted about one")
	println( "subsystem without access to the other.")
end

#------------------------------------------------------------------------------#
"Perform comprehensive tests on States"
function test()
	@assert bitindex(5, 3) == BitVector([1,0,0])
	@assert bitstring(5, 3) == "100"
	@assert decindex("100") == 5
	@assert basislabel(5, 3) == "|5:100⟩"
	@assert all(decindex(bitindex(i, 3)) == i for i in 1:8)
	@assert bitket("100")["100"] == 1
	@assert bitket("100")[Bool[1,0,0]] == 1
	@assert isclose(statefromtensor(tensorview(bitket("100000"))), bitket("100000"))
	@assert findfirst( !iszero, tensorview(bitket("100"))) == CartesianIndex(2,1,1)
	@assert findfirst( !iszero, tensorview(bitket("001"))) == CartesianIndex(1,1,2)
	@assert isclose( ON ⊗ ON ⊗ OFF, bitket("110"))
	@assert isapprox( OFF' * OFF, 1 + 0im)
	@assert isclose( 2OFF + 3.5ON, ket([2,3.5]))
	@assert isclose(normalise( 2OFF+ON), ket([2,1])/sqrt(5))
	@assert isclose( OFF-OFF, zeros(ComplexF64,2,1))
	@assert norm(normalise(ket([3,4])).amp) ≈ 1
	@assert !isnormalised( 2OFF + ON)
	@assert isnormalised(normalise( 2OFF + ON))
	@assert isapprox( probability(2OFF + ON, 1), 4/5)

	pure =  DensityState( normalise(OFF + ON))
	mixed = mixture( [OFF,ON], [0.5,0.5])
	@assert isapprox( purity(pure), 1)
	@assert isapprox( purity(mixed), 0.5)
	@assert isapprox( pure[1,2], 0.5)
	@assert isapprox( mixed[1,2], 0)
	@assert isapprox( tr(mixed.matrix), 1)

    # Partial traces: product states
    ρ = DensityState(OFF ⊗ ON)
    @assert isclose(partialtrace(ρ, 2).matrix, DensityState(OFF).matrix)
    @assert isclose(partialtrace(ρ, 1).matrix, DensityState(ON).matrix)

    # Bell state: pure composite state, mixed subsystems
    ψ = normalise(OFF ⊗ OFF + ON ⊗ ON)
    ρ = DensityState(ψ)
    ρA = partialtrace(ρ, 2)
    ρB = partialtrace(ρ, 1)

    @assert isapprox(purity(ρ), 1)
    @assert isapprox(purity(ρA), 0.5)
    @assert isapprox(purity(ρB), 0.5)
    @assert isclose(ρA.matrix, Matrix{ComplexF64}(I, 2, 2) / 2)
    @assert isclose(ρB.matrix, Matrix{ComplexF64}(I, 2, 2) / 2)

    # Three-qubit GHZ state
    ψ = normalise(bitket("000") + bitket("111"))
    ρ = DensityState(ψ)

    # Trace out the middle qubit.
    ρAC = partialtrace(ρ, 2)
    expected = zeros(ComplexF64, 4, 4)
    expected[1,1] = expected[4,4] = 0.5
    @assert isclose(ρAC.matrix, expected)

    # Trace out two qubits, retaining the middle one.
    ρB = partialtrace(ρ, [1, 3])
    @assert isclose(ρB.matrix, Matrix{ComplexF64}(I, 2, 2) / 2)

    # Trace out all qubits.
    @assert isapprox(partialtrace(ρ, [1, 2, 3]), 1)

    # Empty trace leaves the state unchanged.
    @assert isclose(partialtrace(ρ, Int[]).matrix, ρ.matrix)

    # Invalid qubit indices
	attempt_failed = false
	try
		partialtrace(ρ, 0)
		partialtrace(ρ, 4)
		partialtrace(ρ, [2, 2])
	catch err
		err isa ArgumentError || rethrow()
		attempt_failed = true
	end
	@assert attempt_failed

	println( "States.test(): all checks passed")
	true
end

end # module States
