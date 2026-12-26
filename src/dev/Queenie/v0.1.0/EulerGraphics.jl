#==============================================================================#
# EulerGraphics.jl - Optional GLMakie illustrations for Euler.jl
# Include Euler.jl first in the same parent module.
#
# Author: Niall Palfreyman, 30/12/2026 (Euler integration)
#==============================================================================#
module EulerGraphics

#------------------------------------------------------------------------------#
# Exports
#------------------------------------------------------------------------------#
export	argand, show_addition, show_multiplication, show_euler,
	show_interference, complex_field

using GLMakie
include( "Euler.jl")
using .Euler

#==============================================================================#
# Module methods
#==============================================================================#
"""Draw a complex plane."""
function plane( title, radius)
	fig = Figure(size=(650,600))
	ax = Axis(fig[1,1]; title, xlabel="Real", ylabel="Imaginary",
			  aspect=DataAspect(), limits=(-radius,radius,-radius,radius))

	hlines!( ax, [0.0]; color=:grey80)
	vlines!( ax, [0.0]; color=:grey80)

	fig, ax
end

#------------------------------------------------------------------------------#
"""Draw an arrow from origin to z."""
function vector!( ax, z; origin=0im, color=:royalblue)
	x,y = Float64(real(origin)),Float64(imag(origin))
	dx,dy = Float64(real(z)),Float64(imag(z))

	arrows!(ax, [Point2f(x,y)], [Vec2f(dx,dy)]; color, arrowsize=15)
end

#------------------------------------------------------------------------------#
"""Represent z as an arrow in the Argand diagram."""
function argand( z::Number)
	fig,ax = plane("Complex number: $(pretty(z))", max(1.2,1.2*abs(z)))
	vector!(ax,z)
	fig
end

#------------------------------------------------------------------------------#
"""Represent complex addition as vector addition."""
function show_addition( a::Number,b::Number)
	fig,ax = plane("Addition: a + b", max(1.2,1.2*maximum(abs,(a,b,a+b))))

	vector!(ax,a)
	vector!(ax,b; origin=a,color=:orange)
	vector!(ax,a+b; color=:forestgreen)

	fig
end

#------------------------------------------------------------------------------#
"""Represent complex multiplication as vector transformation."""
function show_multiplication( a::Number,b::Number)
	fig,ax = plane("Multiplication: ab", max(1.2,1.2*maximum(abs,(a,b,a*b))))

	vector!(ax,a)
	vector!(ax,b; color=:orange)
	vector!(ax,a*b; color=:forestgreen)

	fig
end

#------------------------------------------------------------------------------#
"""Represent Euler's formula as vector rotation."""
function show_euler( theta::Real)
	fig,ax = plane("Euler's formula: θ = $(round(theta;digits=3)) rad", 1.2)
	ts = range(0,2pi;length=361)

	lines!(ax,cos.(ts),sin.(ts);color=:grey50)
	vector!(ax,cisangle(theta);color=:crimson)

	fig
end

#------------------------------------------------------------------------------#
"""Illustrate interference through complex-amplitude addition."""
function show_interference( a::Number, b::Number)
	fig,ax = plane("Interference: |a+b|² = $(round(abs2(a+b);digits=3))",
				   max(1.2,1.2*maximum(abs,(a,b,a+b))))
	
	vector!(ax,a)
	vector!(ax,b; origin=a,color=:orange)
	vector!(ax,a+b; color=:forestgreen)

	fig
end

#------------------------------------------------------------------------------#
"""    complex_field( xs, ys, values; representation=:phase)

Display a sampled 2D classical complex field. `values[i,j]` corresponds to
`xs[i], ys[j]`. `:phase` shows phase (undefined at zeros, masked),
`:magnitude` shows |z|, and `:combined` uses phase hue and magnitude brightness.
This is a visual foundation for later field-mode and QFT lessons, not a
representation of a quantum field operator.
"""
function complex_field( xs::AbstractVector, ys::AbstractVector,
					values::AbstractMatrix{<:Number}; representation=:phase)
	size(values) == (length(xs),length(ys)) ||
		throw(DimensionMismatch("values must have size (length(xs), length(ys))"))
	representation in (:phase,:magnitude,:combined) ||
		throw(ArgumentError("representation must be :phase, :magnitude or :combined"))

	fig = Figure(size=(700,580))
	ax = Axis(fig[1,1]; xlabel="x",ylabel="y",title="Complex field: $(representation)",
			  aspect=DataAspect())
	
	magnitudes = abs.(values)
	if representation == :magnitude
		hm = heatmap!(ax,xs,ys,magnitudes;colormap=:viridis)
		Colorbar(fig[1,2],hm;label="Magnitude |ψ|")
	elseif representation == :phase
		phases = map(z -> iszero(z) ? NaN : mod2pi(angle(z)), values)
		hm = heatmap!(ax,xs,ys,phases;colormap=:hsv,colorrange=(0,2pi))
		Colorbar(fig[1,2],hm;label="Phase (radians)")
	else
		peak = maximum(magnitudes;init=0.0)
		# HSV hue follows phase; value follows normalised magnitude.
		colors = map(values,magnitudes) do z,m
			h = iszero(z) ? 0.0 : mod2pi(angle(z))/(2pi)
			v = iszero(peak) ? 0.0 : m/peak
			GLMakie.Colors.HSV(h*360,1.0,v)
		end
		heatmap!(ax,xs,ys,colors)
	end

	fig
end

#==============================================================================#
# Demonstration code
#==============================================================================#
function demo()
    println("\nEulerGraphics: Complex-plane illustrations\n")

    a, b = 1 + im, -0.5 + 1im

    display(argand(a))
    display(show_addition(a, b))
    display(show_euler(π/3))

    nothing
end

end # module EulerGraphics
