#==============================================================================#
# Tensors.jl - Fundamental tensor algebra utilities for Queenie
#
# Author: Niall Palfreyman, 30/12/2026 (Euler integration)
#==============================================================================#
module Tensors

#------------------------------------------------------------------------------#
# Exports
#------------------------------------------------------------------------------#
export	Tensor, ⊗, ↑, kpow, ident, isclose, ishermitian, isunitary, ispermutation

# Re-export Euler:
export	format_complex, pretty, PrettyComplex, fc, cisangle, polar, rotate,
	phase, amplitude2, interference, arrow, addition_path,
	multiplication_path, unitcircle

using LinearAlgebra
# Euler is a standalone sibling module, loaded here for existing callers.
include("Euler.jl")
import .Euler: format_complex, pretty, fc

#==============================================================================#
# Module types
#==============================================================================#
"""
	Tensor{T,N}

Abstract base type for tensor-like objects used throughout Queenie.

A Tensor behaves as an AbstractArray and therefore participates naturally
in Julia's array ecosystem.
"""
abstract type Tensor{T,N} <: AbstractArray{T,N} end

#==============================================================================#
# Module methods
#==============================================================================#
"""Tensor (Kronecker) product."""
const ⊗ = Base.kron

#------------------------------------------------------------------------------#
"""Kronecker power, with `T ↑ 0 == 1`."""
function kpow(T::AbstractArray, d::Integer)
	d < 0 && throw(ArgumentError("Kronecker power must be non-negative."))
	d == 0 && return 1

	result = T
	for _ in 2:d
		result = kron(result, T)
	end

	result
end

kpow( x::Number, d::Integer) = x^d
const ↑ = kpow

#==============================================================================#
# Matrix utilities
#------------------------------------------------------------------------------#
"""Approximate equality test."""
function isclose(T::Union{AbstractArray,Number}, U::Union{AbstractArray,Number}, tol::Float64=1e-6)
	all(abs.(T .- U) .< tol)
end

#------------------------------------------------------------------------------#
"""
	ident(d=1)

d-qubit identity matrix.

Dimensions:
	d = 0 -> 1
	d = 1 -> 2 × 2
	d = 2 -> 4 × 4
	d = 3 -> 8 × 8
	...
"""
function ident(d::Int=1)
	d < 0 && throw(ArgumentError("Identity dimension must be non-negative."))
	d == 0 && return 1

	I2 = Matrix{Float64}(I, 2, 2)
	I2 ↑ d
end

#------------------------------------------------------------------------------#
"""Test whether T is Hermitian."""
function ishermitian(T)
	m,n = size(T)
	m == n || return false

	isclose(adjoint(T), T)
end

#------------------------------------------------------------------------------#
"""Test whether T is unitary."""
function isunitary(T)
	m,n = size(T)
	m == n || return false

	isclose(adjoint(T)*T, Matrix(I,m,m))
end

#------------------------------------------------------------------------------#
"""Test whether T is a permutation matrix."""
function ispermutation(T)
	m,n = size(T)
	m == n || return false
	all(x -> x == 0 || x == 1, T) || return false

	all(sum(T,dims=1) .== 1) && all(sum(T,dims=2) .== 1)
end

#==============================================================================#
# Tensor formatting
#==============================================================================#
const DISPLAY_PAD = 2

"""
	_tensor_strings(T)

Return:
	entries :: Array{String,N}
	widths  :: Int

where entries contains the formatted representation of each tensor element and
widths is the maximum width needed to display any element.
"""
function _tensor_strings(T)
	entries = similar(T, String)
	maxwidth = 0

	for I in CartesianIndices(T)
		entry = format_complex(T[I])
		entries[I] = entry
		maxwidth = max(maxwidth, length(entry))
	end

	entries, maxwidth
end

#------------------------------------------------------------------------------#
"""Return an AbstractArray as a prettily formatted string."""
function pretty(AA)
	entries, width = _tensor_strings(AA)
	_pretty_entries(entries, width)
end

#------------------------------------------------------------------------------#
function _pretty_entries(entries::AbstractArray{String,1}, width)
	row = [lpad(s, width + DISPLAY_PAD) for s in entries]
	join(row)
end

#------------------------------------------------------------------------------#
function _pretty_entries(entries::AbstractArray{String,N}, width) where N
	slices = String[]
	for i in axes(entries,1)
		push!(slices, _pretty_entries(selectdim(entries,1,i), width))
	end
	join(slices, "\n")
end

#------------------------------------------------------------------------------#
function _compact_tensor(T)
	entries, _ = _tensor_strings(T)
	_compact_entries(entries)
end

#------------------------------------------------------------------------------#
_compact_entries(entries::AbstractArray{String,1}) = join(entries, " ")
function _compact_entries(entries::AbstractArray{String,N}) where N
	parts = String[]
	for i in axes(entries,1)
		push!(parts, _compact_entries(selectdim(entries,1,i)))
	end
	"[" * join(parts, "; ") * "]"
end

#------------------------------------------------------------------------------#
Base.string(T::Tensor) = _compact_tensor(T)

#------------------------------------------------------------------------------#
"""
	show( io, Tensor)

	Display Tensor inside arrays, dictionaries, logging output, etc.
"""
function Base.show(io::IO, T::Tensor)
	println(io, _compact_tensor(T))
end

#------------------------------------------------------------------------------#
"""
	show( io, ::MIME"text/plain", Tensor)

	Pretty REPL display.
"""
function Base.show(io::IO, ::MIME"text/plain", T::Tensor)
	println(io, "Tensor", size(T), ":")
	println(io, pretty(T))
end

#==============================================================================#
# Demonstration
#==============================================================================#
"""Demonstrate tensor operations and formatting."""
function demo()
	A = [1 2; 0 1]
	B = [1 3; 0 1]

	println("A = $A")
	println("\nB =")
	display(B)

	println("\nA ⊗ B =")
	display(A ⊗ B)

	println("\nB ↑ 2 =")
	display(B ↑ 2)

	println()
	H = [1 im; -im 1]
	println(pretty(H))
	println("Hermitian? ", ishermitian(H))

	println()
	U = [0 im; -im 0]
	println(U)
	println(pretty(U))
	println("Unitary? ", isunitary(U))
end

end # module Tensors
