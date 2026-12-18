#==============================================================================#
# Operators.jl - Queenie local operators, sequential and parallel circuits
# Requires the user's current States.jl and Tensors.jl in this directory.
#==============================================================================#
module Operators
using LinearAlgebra: I, tr, mul!
include("States.jl")
using .States
import .States: nbits, ishermitian, isunitary
import .States.Tensors

export Operator, GateApplication, GateSequence, GateParallel, apply!, matrix,
       trace, projector, ▷, rotation, g_Id, g_X, g_Y, g_Z, g_Not,
       s_x, s_y, s_z, g_H, g_Rx, g_Ry, g_Rz, g_Swap,
       c_Not, c_Not0, cc_Not, g_Toffoli, ctrl, demo, test
export State, DensityState, ket, bra, qubit, basis, bitket, off, on, OFF, ON,
       isket, isbra, nbits, amps, normalise, normalise!, isnormalised,
       density, mixture, purity, probability, prob, phase, proborder,
       bitindex, bitstring, decindex, basislabel, tensorview, statefromtensor
export Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
       ishermitian, isunitary, ispermutation

"""A local 2^k × 2^k operator, independent of register size."""
struct Operator <: Tensor{ComplexF64,2}
    matrix::Matrix{ComplexF64}
    function Operator(M::AbstractMatrix)
        n, m = size(M)
        n == m && n >= 2 && ispow2(n) ||
            throw(ArgumentError("Operator must be square, dimension 2^k, k >= 1"))
        new(ComplexF64.(M))
    end
end
Base.IndexStyle(::Type{Operator}) = IndexCartesian()
Base.size(op::Operator) = size(op.matrix)
Base.axes(op::Operator) = axes(op.matrix)
Base.getindex(op::Operator, i::Integer, j::Integer) = op.matrix[i,j]
nbits(op::Operator) = trailing_zeros(size(op,1))
Base.adjoint(op::Operator) = Operator(Matrix(adjoint(op.matrix)))
ishermitian(op::Operator) = Tensors.ishermitian(op.matrix)
isunitary(op::Operator) = Tensors.isunitary(op.matrix)
trace(op::Operator) = tr(op.matrix)
Base.:*(a::Operator, b::Operator) = Operator(a.matrix*b.matrix)
Base.:*(z::Number, op::Operator) = Operator(z.*op.matrix)
Base.:*(op::Operator, z::Number) = z*op
Base.:+(a::Operator, b::Operator) = Operator(a.matrix+b.matrix)
Base.:-(a::Operator, b::Operator) = Operator(a.matrix-b.matrix)

# Unplaced operators: the actual Kronecker product, with no register placement.
Base.kron(a::Operator, b::Operator) = Operator(kron(a.matrix,b.matrix))

"""Project onto a normalised ket; this is not a complete measurement."""
function projector(ψ::State)
    isket(ψ) || throw(ArgumentError("Projector requires a ket"))
    isnormalised(ψ) || throw(ArgumentError("Projector requires a normalised ket"))
    v = amps(ψ)
    Operator(v*v')
end

# An abstract supertype avoids Any while allowing nested circuit structures.
abstract type AbstractCircuitStep end

"""A local operator placed on ordered, distinct 1-based qubit positions."""
struct GateApplication <: AbstractCircuitStep
    op::Operator
    targets::Vector{Int}
    function GateApplication(op::Operator, targets::AbstractVector{<:Integer})
        t = Int.(targets)
        length(t) == nbits(op) || throw(DimensionMismatch("Operator width and targets differ"))
        all(>(0), t) || throw(ArgumentError("Qubit indices must be positive"))
        length(unique(t)) == length(t) || throw(ArgumentError("Targets must be distinct"))
        new(op, t)
    end
end

"""Sequential circuit. Steps may be placed gates or parallel groups."""
struct GateSequence <: AbstractCircuitStep
    steps::Vector{AbstractCircuitStep}
    GateSequence(steps::AbstractVector{<:AbstractCircuitStep}) =
        new(AbstractCircuitStep[steps...])
end

"""
    GateParallel(branches)

Independent circuits on disjoint qubits. Branch structure is retained for
inspection; execution is sequential internally because the branches commute.
"""
struct GateParallel <: AbstractCircuitStep
    branches::Vector{GateSequence}
    function GateParallel(branches::AbstractVector{<:GateSequence})
        isempty(branches) && throw(ArgumentError("Parallel group must have branches"))
        seen = Set{Int}()
        for branch in branches
            qubits = _usedqubits(branch)
            isempty(intersect(seen, qubits)) ||
                throw(ArgumentError("Parallel branches must use disjoint qubits"))
            union!(seen, qubits)
        end
        new(collect(branches))
    end
end

const GateStep = Union{Operator,GateApplication,GateSequence,GateParallel}
const PlacedStep = Union{GateApplication,GateSequence,GateParallel}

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

nbits(ga::GateApplication) = maximum(ga.targets)
nbits(gs::GateSequence) = isempty(gs.steps) ? 0 : maximum(nbits, gs.steps)
nbits(gp::GateParallel) = maximum(nbits, gp.branches)

# Turn an unplaced local operator into a gate on qubits 1:nbits(op).
_placed(op::Operator) = GateApplication(op, collect(1:nbits(op)))
_placed(step::AbstractCircuitStep) = step
_sequence(gs::GateSequence) = gs
_sequence(x::Union{Operator,GateApplication,GateParallel}) =
    GateSequence(AbstractCircuitStep[_placed(x)])

# Flatten only sequential nesting. Parallel branches remain identifiable.
_steps(gs::GateSequence) = copy(gs.steps)
_steps(x::Union{Operator,GateApplication,GateParallel}) =
    AbstractCircuitStep[_placed(x)]

"""
    a ▷ b

Sequential circuit: execute `a`, then `b`. Unplaced operators default to
qubits 1:nbits(op). Sequential brackets flatten; parallel groups remain intact.
"""
▷(a::GateStep, b::GateStep) = GateSequence(vcat(_steps(a), _steps(b)))

"""Mathematical composition: `a ∘ b` executes `b` first, then `a`."""
Base.:∘(a::GateStep, b::GateStep) = GateSequence(vcat(_steps(b), _steps(a)))

# A placed/circuit tensor product means independent, parallel branches.
# Operator ⊗ Operator above retains ordinary Kronecker-matrix semantics.
_branches(gp::GateParallel) = copy(gp.branches)
_branches(x::Union{Operator,GateApplication,GateSequence}) = GateSequence[_sequence(x)]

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
# Direct state-vector application, unchanged in its essential algorithm.
#------------------------------------------------------------------------------
"""Apply a local operator in place to ordered target qubits, MSB first."""
function apply!(ψ::State, op::Operator, targets::AbstractVector{<:Integer})
    isket(ψ) || throw(ArgumentError("Gate application requires a ket"))
    n = nbits(ψ)
    t = Int.(targets)
    k = length(t)
    k == nbits(op) || throw(DimensionMismatch("Operator width and targets differ"))
    all(q -> 1 <= q <= n, t) || throw(BoundsError(1:n, t))
    length(unique(t)) == k || throw(ArgumentError("Targets must be distinct"))
    masks = [1 << (n-q) for q in t]
    combined = foldl(|, masks; init=0)
    blocksize = 1 << k
    offsets = Vector{Int}(undef, blocksize)
    for configuration in 0:(blocksize-1)
        offset = 0
        for position in 1:k
            ((configuration >> (k-position)) & 1) == 0 || (offset |= masks[position])
        end
        offsets[configuration+1] = offset
    end
    inputblock = Vector{ComplexF64}(undef, blocksize)
    outputblock = similar(inputblock)
    amplitudes = amps(ψ)
    @inbounds for groupbase in 0:(length(amplitudes)-1)
        (groupbase & combined) == 0 || continue
        for i in 1:blocksize
            inputblock[i] = amplitudes[groupbase+offsets[i]+1]
        end
        mul!(outputblock, op.matrix, inputblock)
        for i in 1:blocksize
            amplitudes[groupbase+offsets[i]+1] = outputblock[i]
        end
    end
    ψ
end

function (op::Operator)(ψ::State, q::Int=1)
    width = nbits(op)
    1 <= q && q+width-1 <= nbits(ψ) ||
        throw(BoundsError(1:nbits(ψ), q:(q+width-1)))
    result = State(ψ.amp)
    apply!(result, op, collect(q:q+width-1))
end
function (op::Operator)(ψ::State, targets::AbstractVector{<:Integer})
    result = State(ψ.amp)
    apply!(result, op, targets)
end
(op::Operator)(q::Int) = GateApplication(op, collect(q:q+nbits(op)-1))
(op::Operator)(targets::AbstractVector{<:Integer}) = GateApplication(op, targets)

function (ga::GateApplication)(ψ::State)
    result = State(ψ.amp)
    apply!(result, ga.op, ga.targets)
end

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

"""Apply a circuit or parallel group without changing the original ket."""
function (c::Union{GateSequence,GateParallel})(ψ::State)
    result = State(ψ.amp)
    apply!(result, c)
end

#------------------------------------------------------------------------------
# Gates
#------------------------------------------------------------------------------
g_Id() = Operator(Matrix{ComplexF64}(I,2,2))
g_X() = Operator([0 1; 1 0])
g_Y() = Operator([0 -im; im 0])
g_Z() = Operator([1 0; 0 -1])
g_H() = Operator([1 1; 1 -1] ./ sqrt(2))
const g_Not = g_X
const s_x = g_X()
const s_y = g_Y()
const s_z = g_Z()
function rotation(axis::AbstractVector{<:Real}, θ::Real)
    length(axis)==3 && isapprox(sum(abs2,axis),1;atol=1e-10) ||
        throw(ArgumentError("Rotation axis must be a real unit 3-vector"))
    σ = axis[1]*s_x.matrix + axis[2]*s_y.matrix + axis[3]*s_z.matrix
    Operator(cos(θ/2)*Matrix{ComplexF64}(I,2,2)-im*sin(θ/2)*σ)
end
g_Rx(θ::Real=π/2) = rotation([1.0,0,0], θ)
g_Ry(θ::Real=π/2) = rotation([0.0,1,0], θ)
g_Rz(θ::Real=π/2) = rotation([0.0,0,1], θ)
g_Swap() = Operator(ComplexF64[1 0 0 0; 0 0 1 0; 0 1 0 0; 0 0 0 1])
g_Swap(q1::Int, q2::Int) = GateApplication(g_Swap(), [q1,q2])

function _controlled_matrix(op::Operator; onzero::Bool=false)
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
function ctrl(control::Int, target::Int, op::Operator)
    nbits(op)==1 || throw(ArgumentError("Use ctrl(control, targets, op) for multi-qubit targets"))
    GateApplication(_controlled_matrix(op), [control,target])
end
ctrl(control::Int, targets::AbstractVector{<:Integer}, op::Operator) =
    GateApplication(_controlled_matrix(op), [[control]; Int.(targets)])
c_Not(control::Int=1, target::Int=2) = ctrl(control,target,g_X())
c_Not0(control::Int=1, target::Int=2) =
    GateApplication(_controlled_matrix(g_X();onzero=true), [control,target])
function cc_Not(c1::Int=1, c2::Int=2, target::Int=3)
    GateApplication(_controlled_matrix(_controlled_matrix(g_X())), [c1,c2,target])
end
const g_Toffoli = cc_Not

# Dense matrices are for inspection, not large-register simulation.
matrix(op::Operator) = op.matrix
function matrix(c::AbstractCircuitStep, n::Int=nbits(c))
    n >= 1 && nbits(c) <= n || throw(ArgumentError("Register too small"))
    d = 1 << n
    M = Matrix{ComplexF64}(undef, d, d)
    for j in 1:d
        M[:,j] = amps(c(basis(n,j)))
    end
    Operator(M)
end

Base.string(op::Operator) =
    string(nbits(op), "-qubit Operator:\n", @invoke Base.string(op::Tensor))
Base.show(io::IO, op::Operator) = print(io, string(op))
Base.show(io::IO, ga::GateApplication) = print(io, "GateApplication(", ga.targets, ")")
Base.show(io::IO, gs::GateSequence) = print(io, "GateSequence(", length(gs.steps), " steps)")
Base.show(io::IO, gp::GateParallel) = print(io, "GateParallel(", length(gp.branches), " branches)")
function Base.show(io::IO, ::MIME"text/plain", op::Operator)
    print(io, nbits(op), "-qubit Operator: ")
    @invoke Base.show(io, MIME("text/plain"), op::Tensor)
end

"""Demonstrate sequential and parallel circuit structure."""
function demo()
    a = g_H()(1); b = g_X()(3); c = c_Not(1,3)
    circuit = (a ⊗ b) ▷ c
    println("Circuit: ", circuit)
    println("First stage: ", circuit.steps[1])
    display(circuit(bitket("000")))
    display(matrix(circuit,3))
end

"""Test gates, composition, disjointness, grouping, and dense representations."""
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
    P=projector(OFF)
    @assert ishermitian(P) && isclose(P*P,P)
    println("Operators.test(): all checks passed")
    true
end
end # module Operators
