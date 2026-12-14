#==============================================================================#
# States.jl - Quantum state vectors and basis-index conversions for Queenie
# Depends only on the standalone Tensors.jl in the same directory. Supports the
# tensor-engine implementation required to apply Operators with realistic
# computational complexity.
#
# Author: Niall Palfreyman, 12/12/2026
#==============================================================================#
module States

using LinearAlgebra: norm
include("Tensors.jl")
using .Tensors

export State, ket, bra, qubit, basis, bitket, off, on, OFF, ON,
       isket, isbra, nbits, amps, normalise, normalise!, density,
       prob, phase, proborder, bitvector, bitstring, decindex, basislabel,
       tensorview, statefromtensor, demo
export Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
       ishermitian, isunitary, ispermutation

const BitIndex = AbstractVector{Bool}

#==============================================================================#
# Basis indexing: Julia's 1-based amplitude index; leftmost bit is the MSB.
#==============================================================================#
"""bitvector(i, n): represent 1-based decimal index i as n bits, MSB first."""
function bitvector(i::Integer, n::Integer)
    n >= 1 || throw(ArgumentError("Bit width must be positive"))
    1 <= i <= (big(1) << n) || throw(ArgumentError("Index does not fit in $n bits"))
    BitVector(reverse(digits(big(i) - 1, base=2, pad=Int(n))))
end

"""bitvector(s): parse a nonempty string of 0 and 1 characters."""
function bitvector(s::AbstractString)
    !isempty(s) || throw(ArgumentError("Binary string cannot be empty"))
    all(c -> c == '0' || c == '1', s) ||
        throw(ArgumentError("Binary string must contain only 0 and 1"))
    BitVector([c == '1' for c in s])
end
bitvector(b::BitIndex) = BitVector(b)

#-------------------------------------------------------------------------------
"""bitstring: render bits, or a 1-based index with an explicit width."""
bitstring(b::BitIndex) = join(Int.(b))
bitstring(s::AbstractString) = bitstring(bitvector(s))
bitstring(i::Integer, n::Integer) = bitstring(bitvector(i, n))

#-------------------------------------------------------------------------------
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
decindex(s::AbstractString) = decindex(bitvector(s))

#-------------------------------------------------------------------------------
"""basislabel: format |decimal:binary⟩ with a 1-based decimal index."""
basislabel(b::BitIndex) = "|$(decindex(b)):$(bitstring(b))⟩"
basislabel(s::AbstractString) = basislabel(bitvector(s))
basislabel(i::Integer, n::Integer) = basislabel(bitvector(i, n))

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

#-------------------------------------------------------------------------------
Base.IndexStyle(::Type{State}) = IndexCartesian()
Base.size(s::State) = size(s.amp)
Base.axes(s::State) = axes(s.amp)
Base.length(s::State) = length(s.amp)
Base.setindex!(s::State, value, i::Integer) = (s.amp[i] = value)
Base.setindex!(s::State, value, i::Integer, j::Integer) = (s.amp[i, j] = value)

#-------------------------------------------------------------------------------
function Base.getindex(s::State, b::BitIndex)
    length(b) == nbits(s) || throw(DimensionMismatch("Expected $(nbits(s)) bits"))
    s[decindex(b)]
end
Base.getindex(s::State, i::Integer) = s.amp[i]
Base.getindex(s::State, i::Integer, j::Integer) = s.amp[i, j]
Base.getindex(s::State, b::AbstractString) = s[bitvector(b)]

#-------------------------------------------------------------------------------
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

#-------------------------------------------------------------------------------
bra(a::AbstractArray) = State(reshape(collect(a), 1, :))
bra(a::Tuple) = bra(collect(a))
bra(a::Number, b::Number, rest::Number...) = bra([a, b, rest...])
function bra(n::Int=1)
    n >= 1 || throw(ArgumentError("Number of qubits must be positive"))
    normalise(bra(randn(ComplexF64, 1 << n)))
end

#-------------------------------------------------------------------------------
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
        p = abs2(beta)
        p <= 1 || throw(ArgumentError("abs2(beta) must be <= 1"))
        alpha = sqrt(max(0.0, 1.0 - p))
    end
    qubit(alpha, beta)
end

#-------------------------------------------------------------------------------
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

#-------------------------------------------------------------------------------
off(n::Int=1) = basis(n, 1)
on(n::Int=1) = basis(n, 1 << n)
const OFF = off(1)
const ON = on(1)

#-------------------------------------------------------------------------------
bitket(b::BitIndex) = basis(length(b), decindex(b))
bitket(s::AbstractString) = bitket(bitvector(s))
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

#==============================================================================#
# Tensor engine: qubit 1 is axis 1, the most significant bit.
#==============================================================================#
"""tensorview(s): (2,2,...) view of amplitudes; no amplitude copy."""
function tensorview(s::State)
    n = nbits(s)
    PermutedDimsArray(reshape(amps(s), ntuple(_ -> 2, n)), reverse(1:n))
end

#-------------------------------------------------------------------------------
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

#-------------------------------------------------------------------------------
"""density(s): unnormalised pure-state outer product |s⟩⟨s|."""
density(s::State) = isket(s) ? s * s' : s' * s

# Probabilities require a normalised state for their sum to be 1.
prob(a::Number, digits::Int=6) = round(abs2(a), digits=digits)
phase(a::Number, digits::Int=6) = round(angle(a), digits=digits)
proborder(s::State) = sortperm(amps(s), by=abs2, rev=true)

#==============================================================================#
# Display
#==============================================================================#
function Base.string(s::State)
    label = isket(s) ? "ket" : "bra"
    "$label-State{$(nbits(s))} " * string(s.amp)
end

#-------------------------------------------------------------------------------
Base.show(io::IO, s::State) = print(io, string(s))
function Base.show(io::IO, ::MIME"text/plain", s::State)
    println(io, "$(nbits(s))-qubit ", isket(s) ? "ket" : "bra", " state:")
    for i in 1:length(s)
        a = s[i]
        println(io, basislabel(i, nbits(s)), " : ", format_complex(a),
                " : weight=", abs2(a), " : phase=", angle(a))
    end
end

#==============================================================================#
# Embedded tests
#==============================================================================#
function demo()
    @assert bitvector(5, 3) == BitVector([1,0,0])
    @assert bitstring(5, 3) == "100"
    @assert decindex("100") == 5
    @assert basislabel(5, 3) == "|5:100⟩"
    @assert all(decindex(bitvector(i, 3)) == i for i in 1:8)
    @assert bitket("100")["100"] == 1
    @assert bitket("100")[Bool[1,0,0]] == 1
    @assert isclose(statefromtensor(tensorview(bitket("100000"))), bitket("100000"))
    @assert findfirst( !iszero, tensorview(bitket("100"))) == CartesianIndex(2,1,1)
    @assert findfirst( !iszero, tensorview(bitket("001"))) == CartesianIndex(1,1,2)
    @assert isclose( ON ⊗ ON ⊗ OFF, bitket("110"))
    @assert isapprox( OFF' * OFF, 1 + 0im)
    @assert isclose( 2OFF + 3.5ON, ket([2,3.5]))
    @assert isclose( normalise( 2OFF + ON), ket([2,1]) / sqrt(5))
    @assert isclose( OFF - OFF, zeros(ComplexF64, 2, 1))
    @assert norm( normalise(ket([3,4])).amp) ≈ 1
    @assert isapprox( sum(abs2, amps(normalise(ket([3,4])))), 1)
    println("States.demo(): all checks passed")
    true
end

end # module States