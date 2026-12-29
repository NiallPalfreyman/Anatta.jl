#==============================================================================#
# Euler.jl - Complex numbers, phases, and their geometric interpretation.
#
# Author: Niall Palfreyman, 21/12/2026
#==============================================================================#
module Euler

# Externally callable symbols of the Euler module:
export	format_complex, pretty, PrettyComplex, fc, cisangle, polar, rotate,
	phase, amplitude2, interference, arrow, addition_path,
	multiplication_path, unitcircle

using Printf: @sprintf

#==============================================================================#
# Module constants
#==============================================================================#
const DISPLAY_DIGITS = 3

#==============================================================================#
# Module methods
#==============================================================================#
# Number formatting
#------------------------------------------------------------------------------#
# _format_real: Values sufficiently close to zero are suppressed and returned as "";
# Values sufficiently close to an integer are displayed as integers.
#------------------------------------------------------------------------------#
function _format_real( x::Real, digits::Integer)
	tol = 0.5 * 10.0^(-digits)
	abs(x) < tol && return ""

	if isfinite(x) && abs(x) <= typemax(Int)
		n = round(Int, x)
		abs(x - n) < tol && return string(n)
	end

	@sprintf( "%.*f", digits, x)
end

#------------------------------------------------------------------------------#
"""    format_complex( z::Number; digits=3)

Compact human-readable Cartesian form. Values rounding to zero are omitted;
near-integers are shown as integers. Retains Queenie's original default style.
Examples:
	1e-7             -> "0"
	1 + 0im          -> "1"
	0 + 2im          -> "2im"
	0 - 2im          -> "-2im"
	3 + 4im          -> "3+4im"
	3 - 4im          -> "3-4im"
"""
function format_complex( z::Number; digits::Integer=DISPLAY_DIGITS)
	0 <= digits <= 15 || throw(ArgumentError("digits must be between 0 and 15"))

	re = _format_real( real(z), digits)
	im = _format_real( imag(z), digits)

	isempty(re) && isempty(im)  && return "0"
	isempty(im)                 && return re
	isempty(re)                 && return im * "im"
	startswith(im, "-")         && return re * im * "im"

	re * "+" * im * "im"
end

#------------------------------------------------------------------------------#

#------------------------------------------------------------------------------#
# PrettyComplex: display-only representation and its methods
#------------------------------------------------------------------------------#
"""    PrettyComplex

Display-only wrapper; `z` remains an ordinary number for calculations.
"""
struct PrettyComplex{ T<:Number}
	value::T
	digits::Int
end

"""    pretty( z; digits=3)

Wrap the complex number 'z' for display-only; `z` remains an ordinary number for calculations.
"""
function pretty( z::Number; digits::Integer=DISPLAY_DIGITS)
	0 <= digits <= 15 || throw(ArgumentError("digits must be between 0 and 15"))
	PrettyComplex(z, Int(digits))
end

Base.show( io::IO, p::PrettyComplex) = print(io, format_complex(p.value; digits=p.digits))
Base.show( io::IO, ::MIME"text/plain", p::PrettyComplex) = show(io, p)
const fc = format_complex

#------------------------------------------------------------------------------#
"""Unit complex number exp(im*theta), with theta in radians."""
cisangle( theta::Real) = cis(theta)

#------------------------------------------------------------------------------#
"""Complex number of magnitude r >= 0 and angle theta (radians)."""
function polar(r::Real, theta::Real)
	r >= 0 || throw(ArgumentError("magnitude must be nonnegative"))
	r * cisangle(theta)
end

#------------------------------------------------------------------------------#
"""Anticlockwise rotation through theta radians."""
rotate(z::Number, theta::Real) = z * cisangle(theta)

#------------------------------------------------------------------------------#
"""Principal phase of nonzero z in radians."""
function phase(z::Number)
	iszero(z) && throw(DomainError(z, "zero has no defined phase"))
	angle(z)
end

#------------------------------------------------------------------------------#
"""Squared modulus; a probability only in the appropriate normalised context."""
amplitude2(z::Number) = abs2(z)

#------------------------------------------------------------------------------#
"""Coherent sum and squared modulus (not necessarily a probability)."""
function interference(a::Number, b::Number)
	amplitude = a + b
	(; amplitude, magnitude2=abs2(amplitude))
end

#==============================================================================#
# Backend-neutral coordinates, suitable for future spatial complex fields.
#------------------------------------------------------------------------------#
_point( z::Number) = (Float64(real(z)), Float64(imag(z)))

#------------------------------------------------------------------------------#
arrow( z::Number; origin::Number=0im) = (; start=_point(origin), stop=_point(origin+z))

#------------------------------------------------------------------------------#
addition_path( a::Number, b::Number) =
	(; first=arrow(a), second=arrow(b; origin=a), result=arrow(a+b))

#------------------------------------------------------------------------------#
multiplication_path( a::Number, b::Number) =
	(; first=arrow(a), factor=arrow(b), result=arrow(a*b),
		magnitude_product=abs(a)*abs(b), angle_sum=angle(a)+angle(b))

#------------------------------------------------------------------------------#
function unitcircle(; samples::Integer=181)
	samples >= 3 || throw(ArgumentError("samples must be at least 3"))
	
	[_point(cis(t)) for t in range(0, 2pi; length=samples)]
end

#==============================================================================#
# Demonstration code
#==============================================================================#
function demo()
    println("\nEuler: Complex numbers and rotations\n")

    z = 1 + 2im
    θ = π/2

    println("z                 = ", pretty(z))
    println("Magnitude |z|     = ", abs(z))
    println("Phase arg(z)      = ", round(phase(z); digits=3))
    println("exp(iπ/2)         = ", pretty(cisangle(θ)))
    println("Rotate z by π/2   = ", pretty(rotate(z, θ)))

    a, b = 1 + im, -1 + im
    result = interference(a, b)

    println("\nInterference:")
    println("a                 = ", pretty(a))
    println("b                 = ", pretty(b))
    println("a + b             = ", pretty(result.amplitude))
    println("|a + b|²          = ", result.magnitude2)

    nothing
end

end # module Euler
