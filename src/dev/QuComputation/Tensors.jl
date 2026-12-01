#=======================================================================================#
"""
	Tensors

This module contains the basic mathematical structure underpinning quantum theory: Tensors.
It forms the definitional base for the Queenie package for experimenting with quantum
computation.

Author: Niall Palfreyman, 30/10/2026
"""
module Tensors

# Externally callable symbols of the Tensors module:
export Tensor, ⊗, ↑, kpow, ident, isclose, ishermitian, isunitary, ispermutation, format_complex

# Imports:
using LinearAlgebra: I, adjoint
using Printf

#========================================================================================#
# Module types:
#-----------------------------------------------------------------------------------------
"""
	Tensor

A Tensor derives from AbstractArray or a Number.
"""
abstract type Tensor{T,N} <: AbstractArray{T,N} end

#========================================================================================#
# Module methods:
#-----------------------------------------------------------------------------------------
"""
	Tensor product ⊗

Define ∘ as an infix operator for the tensor (or Kronecker) product of two Tensors.
"""
⊗ = Base.kron

#-----------------------------------------------------------------------------------------
"""
	kpow( T::AbstractArray, d::Int)

Kronecker the Tensor T d times with itself.
"""
function kpow( T::AbstractArray, d::Int)
	if d==0
		# Base case:
		return 1.0
	end
	
	# Build Kronecker product:
	Td = T
	for _ in 1:(d-1)
		Td = Td ⊗ T
	end
	Td
end

"Kronecker power of a number n to the integer d."
kpow( n::Number, d::Int) = n^d

# Define ↑ (\uparrow) as infix operator for kpow:
↑ = kpow

#-----------------------------------------------------------------------------------------
"""
	isclose( T::Union{AbstractArray,Number}, U::Union{AbstractArray,Number}, tolerance::Float64=1e-6)

Check if all elements of Tensor T are close to those of Tensor U within the given tolerance.
"""
function isclose( T::Union{AbstractArray,Number}, U::Union{AbstractArray,Number}, tol::Float64=1e-6)
	all(abs.(T.-U) .< tol)
end

#-----------------------------------------------------------------------------------------
"""
	ident( d::Int=1)

Identity matrix in 2^d dimensions (i.e., d-bit)
"""
function ident( d::Int=1)
#	d==0 ? 1 : [1 0;0 1] ↑ d
	[1 0;0 1] ↑ d
end

#-----------------------------------------------------------------------------------------
"""
	ishermitian( T::Tensor)

Check whether the Tensor T is Hermitian (i.e., equal to its own adjoint).
"""
function ishermitian( T::Tensor)
    m, n = size(T)
    m == n || return false
	
	isclose(adjoint(T),T)
end

#-----------------------------------------------------------------------------------------
"""
	isunitary( T::Tensor)

Check whether the Tensor T is unitary (i.e., its inverse is equal to its adjoint).
"""
function isunitary( T::Tensor)
    m, n = size(T)
    m == n || return false

	isclose(adjoint(T)*T, I(size(T,1)))
end

#-----------------------------------------------------------------------------------------
"""
	ispermutation( T::Tensor)

Check whether the Tensor T is a permutation matrix.
"""
function ispermutation( T::Tensor)
    m, n = size(T)
    m == n || return false

    all(x -> x == 0 || x == 1, T) ||
        return false

    all(sum(T, dims=1) .== 1) &&
    all(sum(T, dims=2) .== 1)
end

#========================================================================================#
# Module display methods:
#-----------------------------------------------------------------------------------------
"""
	Extend Base.string() for Tensors
"""
function Base.string( T::Tensor)
    return _compact_tensor( T)
end

#-----------------------------------------------------------------------------------------
"""
	show( io, Tensor)

	Used when Tensor appears inside arrays, dictionaries, logging output, etc.
"""
function Base.show( io::IO, T::Tensor)
    println( io, _compact_tensor( T))
end

#-----------------------------------------------------------------------------------------
"""
	show( io, ::MIME"text/plain", Tensor)

	Pretty REPL display.
"""
function Base.show( io::IO, ::MIME"text/plain", T::Tensor)
    println( io, "Tensor", size(T), ":")
    print( io, _pretty_tensor( T))
end

#========================================================================================#
# Internal formatting utilities:
#-----------------------------------------------------------------------------------------
const DISPLAY_DIGITS = 2		# Display configuration: digits and padding
const DISPLAY_PAD    = 2

#-----------------------------------------------------------------------------------------
"""
	Format a real number.

Values sufficiently close to zero are suppressed and returned as "". Values sufficiently close
to an integer are displayed as integers.
"""
function _format_part( r::Real)
    tol = 0.5 * 10.0^(-DISPLAY_DIGITS)
    abs(r) < tol && return ""

    n = round(Int, r)
    if abs(r - n) < tol
        return string(n)
    end

    @sprintf( "%.*f", DISPLAY_DIGITS, r)
end

#-----------------------------------------------------------------------------------------
"""
Format a complex number.

Examples:

    0                -> "0"
    1 + 0im          -> "1"
    0 + 2im          -> "2im"
    0 - 2im          -> "-2im"
    3 + 4im          -> "3+4im"
    3 - 4im          -> "3-4im"
"""
function format_complex( z::Number)
    re = _format_part(real(z))
    im = _format_part(imag(z))

    if isempty(re) && isempty(im)			# z is essentially zero
        return "0"
    end

    if isempty(im)							# z is essentially real (Im(z) == 0)
        return re
    end

    if isempty(re)							# z is essentially imaginary (Re(z) == 0)
        return im * "i"
    end

    if startswith(im, "-")					# z is fully complex
        return re * "-" * im[2:end] * "im"
	end
    
	return re * "+" * im * "im"
end

#-----------------------------------------------------------------------------------------
"""
	Calculate column-alignment formatting of Tensor T.
"""
function _tensor_strings( T::Tensor)
    entries = [format_complex(T[i,j])
            for i in axes(T,1), j in axes(T,2)]

    widths = [
        maximum(length(entries[i,j]) for i in axes(T,1))
        for j in axes(T,2)
    ]

    return entries, widths
end

#-----------------------------------------------------------------------------------------
"""
	Return Tensor T as a pretty-printed string.
"""
function _pretty_tensor( T::Tensor)
    entries, widths = _tensor_strings(T)
    lines = String[]

    for i in axes(T,1)
        row = String[]

        for j in axes(T,2)
            push!( row, lpad(
				entries[i,j], widths[j] + DISPLAY_PAD
			))
        end
        push!( lines, join(row))
    end

    join( lines, "\n")
end

#-----------------------------------------------------------------------------------------
"""
	Return Tensor T as a compact string.
"""
function _compact_tensor( T::Tensor)
    rows = String[]
    for i in axes(T,1)
        cols = String[]
        for j in axes(T,2)
            push!( cols, format_complex( T[i,j]))
        end
        push!( rows, join(cols, " "))
    end

    "[" * join(rows,"; ") * "]"
end

#========================================================================================#
"""
	demo()

Demonstrate the Tensor type by test-driving all QuBase methods.
"""
function demo()
	A = [1 2;0 1]
	B = [1 3;0 1]
	println( "Here are two 2x2 matrices A and B:")
	display( A)
	display( B)
	println()

	println( "Here is their tensor product A⊗B:")
	display( A ⊗ B)
	println()

	println( "... and here is their tensor product B⊗A:")
	display( B ⊗ A)
	println()

	C = A .+ 1e-6rand(2,2)
	println( "Here is a 2x2 matrix C that is close to the matrix A:")
	display( C)
	println()

	println("Is C close to A? ", isclose(C,A) ? "Yes" : "No")
	println()

	println( "Here is the tensor square of B:")
	display( B ↑ 2)
	println()

	D = [1 im; -im 1]
	println( "Here is a 2x2 ", (ishermitian(D) ? "" : "non-"), "hermitian matrix:")
	display( D)
	println()

	E = [0 im; -im 0]
	println( "Here is a 2x2 ", (isunitary(E) ? "" : "non-"), "unitary matrix:")
	display( E)
	println()

	F = [0 1 0; 1 0 0; 0 0 1]
	println( "Here is a 3x3 ", (ispermutation(F) ? "" : "non-"), "permutation matrix:")
	display( F)
end

end		# ... of module Tensors