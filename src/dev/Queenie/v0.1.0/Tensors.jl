#==============================================================================#
# Tensors.jl
#
# Fundamental tensor algebra utilities.
#
# Forms the mathematical foundation for quantum states and operators.
# It forms the definitional base for the Queenie package for experimenting with
# quantum computation.
#
# Author: Niall Palfreyman, 30/12/2026
#==============================================================================#
module Tensors

# Externally callable symbols of the Tensors module:
export	Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
		ishermitian, isunitary, ispermutation

using LinearAlgebra
using Printf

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
"""
	A ⊗ B

Tensor (Kronecker) product.
"""
const ⊗ = Base.kron

#------------------------------------------------------------------------------
"""
	kpow(T,d)

Kronecker-power: T ↑ 3 == T ⊗ T ⊗ T, with T ↑ 0 == 1
"""
function kpow(T::AbstractArray, d::Integer)
	d < 0 && throw(ArgumentError("Kronecker power must be non-negative."))

	d == 0 && return 1

	result = T
	for _ in 2:d
		result = kron(result, T)
	end
	result
end

kpow(x::Number, d::Integer) = x^d
const ↑ = kpow

#==============================================================================#
# Comparison utilities
#==============================================================================#
"""
	isclose(A,B,tol=1e-6)

Approximate equality test.
"""
function isclose( T::Union{AbstractArray,Number}, U::Union{AbstractArray,Number}, tol::Float64=1e-6)
	all(abs.(T.-U) .< tol)
end

#==============================================================================#
# Identity matrices
#==============================================================================#
"""
	ident(d=1)

d-qubit identity matrix.

Dimensions:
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

#==============================================================================#
# Matrix predicates
#==============================================================================#
"""
	ishermitian(T)

Test whether adjoint(T) == T
"""
function ishermitian(T)
	m,n = size(T)
	m == n || return false

	isclose( adjoint(T), T)
end

#------------------------------------------------------------------------------
"""
	isunitary(T)

Test whether T * adjoint(T) == I
"""
function isunitary(T)
	m,n = size(T)
	m == n || return false

	return isclose( adjoint(T)*T, Matrix(I,m,m))
end

#------------------------------------------------------------------------------
"""
	ispermutation(T)

Test whether T is a permutation matrix.
"""
function ispermutation(T)
	m,n = size(T)
	m == n || return false

	all(x -> x == 0 || x == 1, T) ||
		return false

	return
		all(sum(T,dims=1) .== 1) &&
		all(sum(T,dims=2) .== 1)
end

#==============================================================================#
# Display configuration
#==============================================================================#
const DISPLAY_DIGITS = 3
const DISPLAY_PAD    = 2

#==============================================================================#
# Number formatting
#-----------------------------------------------------------------------------------------
# _format_real: Values sufficiently close to zero are suppressed and returned as "";
# Values sufficiently close to an integer are displayed as integers.
#-----------------------------------------------------------------------------------------
function _format_real(x::Real)
	tol = 0.5 * 10.0^(-DISPLAY_DIGITS)
	abs(x) < tol && return ""

	n = round(Int,x)
	if abs(x-n) < tol
		return string(n)
	end

	return @sprintf( "%.*f", DISPLAY_DIGITS, x)
end

#------------------------------------------------------------------------------
"""
	format_complex(z)

Examples:
	1e-7             -> "0"
	1 + 0im          -> "1"
	0 + 2im          -> "2im"
	0 - 2im          -> "-2im"
	3 + 4im          -> "3+4im"
	3 - 4im          -> "3-4im"
"""
function format_complex(z::Number)
	re = _format_real(real(z))
	im = _format_real(imag(z))

	isempty(re) && isempty(im) && return "0"

	isempty(im) && return re

	isempty(re) && return im * "im"

	if startswith(im,"-")
		return re * "-" * im[2:end] * "im"
	end

	return re * "+" * im * "im"
end

#==============================================================================#
# Internal tensor formatting
#-------------------------------------------------------------------------------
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

    return entries, maxwidth
end

#------------------------------------------------------------------------------
"pretty_tensor: Return AbstractArray AA as a prettily formatted string."
function pretty_tensor(AA)
    entries, width = _tensor_strings(AA)
    _pretty_entries(entries, width)
end

# Recursive pretty_tensor helpers:
#------------------------------------------------------------------------------
function _pretty_entries(entries::AbstractArray{String,1}, width)
    row = [lpad(s, width + DISPLAY_PAD) for s in entries]

    join(row)
end

#------------------------------------------------------------------------------
function _pretty_entries(entries::AbstractArray{String,N}, width) where N
    slices = String[]
    for i in axes(entries,1)
        push!(
            slices,
            _pretty_entries( selectdim(entries,1,i), width)
        )
    end

    join(slices, "\n")
end

#------------------------------------------------------------------------------
"_compact_tensor: Return Tensor T as a compact string."
function _compact_tensor(T)
    entries, _ = _tensor_strings(T)

    _compact_entries(entries)
end

# Recursive _compact_tensor helpers:
#------------------------------------------------------------------------------
function _compact_entries(entries::AbstractArray{String,1})
    join(entries, " ")
end

#------------------------------------------------------------------------------
function _compact_entries(entries::AbstractArray{String,N}) where N
    parts = String[]

    for i in axes(entries,1)
        push!(
            parts,
            _compact_entries( selectdim(entries,1,i))
        )
    end

    "[" * join(parts, "; ") * "]"
end

#==============================================================================#
# Display methods
#==============================================================================#
function Base.string(T::Tensor)
	return _compact_tensor(T)
end

#-----------------------------------------------------------------------------------------
"""
	show( io, Tensor)

	Display Tensor inside arrays, dictionaries, logging output, etc.
"""
function Base.show( io::IO, T::Tensor)
	println( io, _compact_tensor( T))
end

#------------------------------------------------------------------------------
"""
	show( io, ::MIME"text/plain", Tensor)

	Pretty REPL display.
"""
function Base.show( io::IO, ::MIME"text/plain", T::Tensor)
	println( io, "Tensor", size(T), ":")
	println( io, pretty_tensor( T))
end

#==============================================================================#
# Demonstration
#==============================================================================#
"""
	demo()

Demonstrate the Tensor type by test-driving all Queenie Tensor methods.
"""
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
	println(pretty_tensor(H))
	println( "Hermitian? ", ishermitian(H))

	println()
	U = [0 im; -im 0]
	println(U)
	println(pretty_tensor(U))
	println( "Unitary? ", isunitary(U))
end

end # module Tensors