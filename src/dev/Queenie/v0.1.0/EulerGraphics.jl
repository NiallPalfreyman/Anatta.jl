#==============================================================================#
# EulerGraphics.jl - Interactive complex arithmetic for Queenie
#
# Author: Niall Palfreyman, 30/12/2026 (Euler integration)
#==============================================================================#
module EulerGraphics

#==============================================================================#
# Preamble
#==============================================================================#
using GLMakie
include("Euler.jl")
using .Euler: pretty

const PHASE_ANGLES = [0.0, pi/4, pi/2, pi, 5pi/4, 3pi/2, 7pi/4, 2pi]
const PHASE_COLOURS = RGBf[
	RGBf(1, 0, 0), RGBf(1, 0.5, 0), RGBf(1, 1, 0),
	RGBf(0, 0.45, 0), RGBf(0, 1, 1), RGBf(0, 0, 1),
	RGBf(1, 0, 1), RGBf(1, 0, 0)
]

#==============================================================================#
# Public interface
#==============================================================================#
export phasecolour, demo

#------------------------------------------------------------------------------#
# Phase colours
#------------------------------------------------------------------------------#
"""Map complex phase to a cyclic rainbow colour; zero is grey."""
function phasecolour(z::Number)
	iszero(z) && return RGBf(0.5, 0.5, 0.5)

	theta = mod(angle(z), 2pi)
	i = min(searchsortedlast(PHASE_ANGLES, theta), length(PHASE_ANGLES)-1)
	t = (theta-PHASE_ANGLES[i])/(PHASE_ANGLES[i+1]-PHASE_ANGLES[i])
	a, b = PHASE_COLOURS[i], PHASE_COLOURS[i+1]

	RGBf((1-t)*a.r+t*b.r, (1-t)*a.g+t*b.g, (1-t)*a.b+t*b.b)
end

#==============================================================================#
# Implementation
#------------------------------------------------------------------------------#
# Formatting and Argand planes
#------------------------------------------------------------------------------#
phase_label(theta; digits=3) = "$(round(theta/pi; digits))π"

function argand_plane!(ax)
	ts = range(0, 2pi; length=361)
	lines!(ax, cos.(ts), sin.(ts); color=:grey, linestyle=:dash)
	hlines!(ax, [0.0]; color=:grey, linewidth=1)
	vlines!(ax, [0.0]; color=:grey, linewidth=1)

	ax.xzoomlock = true
	ax.yzoomlock = true
	ax.xpanlock = true
	ax.ypanlock = true
	ax
end

#------------------------------------------------------------------------------#
# Complex vectors and addition
#------------------------------------------------------------------------------#
function complex_vector!(ax, value; linewidth=5, linestyle=:solid)
	path = lift(value) do z
		Point2f[Point2f(0, 0), Point2f(real(z), imag(z))]
	end
	endpoint = lift(value) do z
		Point2f[Point2f(real(z), imag(z))]
	end
	colour = lift(phasecolour, value)

	lines!(ax, path; color=colour, linewidth, linestyle)
	scatter!(ax, endpoint; color=colour, markersize=12)
end

#------------------------------------------------------------------------------#
function addition_path!(ax, z1, z2, mode)
	path = lift(z1, z2, mode) do a, b, operation
		operation == :sum ?
			Point2f[Point2f(real(a), imag(a)),
					Point2f(real(a+b), imag(a+b))] : Point2f[]
	end
	lines!(ax, path; color=:dodgerblue, linewidth=3, linestyle=:dash)
end

#------------------------------------------------------------------------------#
# Multiplication as successive rotations
#------------------------------------------------------------------------------#
function rotation_arc(start, sweep)
	n = max(2, ceil(Int, 120*abs(sweep)/pi))
	[begin
		theta = start + t*sweep
		radius = 0.65 + 0.12*theta/(2pi)
		Point2f(radius*cos(theta), radius*sin(theta))
	end for t in range(0, 1; length=n)]
end

#------------------------------------------------------------------------------#
function rotation_arcs!(ax, theta1, theta2, z1, z2, mode)
	first = lift(theta1, z1, z2, mode) do a, u, v, operation
		operation == :product && !iszero(u) && !iszero(v) ?
			rotation_arc(0, a) : Point2f[]
	end
	second = lift(theta1, theta2, z1, z2, mode) do a, b, u, v, operation
		operation == :product && !iszero(u) && !iszero(v) ?
			rotation_arc(a, b) : Point2f[]
	end
	lines!(ax, first; color=:orange, linewidth=4)
	lines!(ax, second; color=:dodgerblue, linewidth=4)
end

#==============================================================================#
# Demonstration
#==============================================================================#
"""
	demo()

Explore z₁, z₂ and their sum or product. Initially,
z₁ = 2exp(0.5πim), z₂ = 1.5exp(0.75πim).
"""
function demo()
	fig = Figure(size=(1500, 1000))
	mode = Observable(:product)

	axes = [Axis(fig[1, i];
		title=("z₁", "z₂", "z₃")[i],
		xlabel="Real", ylabel="Imaginary",
		aspect=AxisAspect(1),
		limits=(-4.2, 4.2, -4.2, 4.2)) for i in 1:3]

	for i in 1:3
		colsize!(fig.layout, i, Auto(false, 1))
	end
	foreach(argand_plane!, axes)

	sliders = SliderGrid(
		fig[4, 1:3],
		(label="|z₁|", range=0:0.001:2, startvalue=2.0,
		 format=x -> string(round(x; digits=3)), snap=false),
		(label="θ₁", range=range(0, 2pi; length=6284),
		 startvalue=pi/2, format=phase_label, snap=false),
		(label="|z₂|", range=0:0.001:2, startvalue=1.5,
		 format=x -> string(round(x; digits=3)), snap=false),
		(label="θ₂", range=range(0, 2pi; length=6284),
		 startvalue=3pi/4, format=phase_label, snap=false);
		value_column_width=110
	)

	r1, t1, r2, t2 = (s.value for s in sliders.sliders)
	z1 = lift((r, t) -> r*cis(t), r1, t1)
	z2 = lift((r, t) -> r*cis(t), r2, t2)
	z3 = lift(z1, z2, mode) do a, b, operation
		operation == :sum ? a+b : a*b
	end

	complex_vector!(axes[1], z1)
	complex_vector!(axes[2], z2)

	# In the third diagram, show both input vectors and their result.
	complex_vector!(axes[3], z1; linewidth=2, linestyle=:dash)
	complex_vector!(axes[3], z2; linewidth=2, linestyle=:dot)
	complex_vector!(axes[3], z3)
	addition_path!(axes[3], z1, z2, mode)
	rotation_arcs!(axes[3], t1, t2, z1, z2, mode)

	for (i, value) in enumerate((z1, z2, z3))
		description = lift(value) do z
			"$(("z₁", "z₂", "z₃")[i]) = $(pretty(z))"
		end
		Label(fig[2, i], description; fontsize=18, tellwidth=false)
	end

	button = Button(fig[3, 2]; label="Switch to addition", width=240)
	on(button.clicks) do _
		mode[] = mode[] == :product ? :sum : :product
		button.label[] = mode[] == :product ?
			"Switch to addition" : "Switch to multiplication"
	end

	explanation = lift(r1, r2, t1, t2, z3, mode) do a, b, alpha, beta, result, operation
		if operation == :sum
			"z₃ = z₁ + z₂ = $(pretty(result))\n" *
			"Blue dashed segment: translate z₂ to the tip of z₁."
		elseif iszero(result)
			"|z₃| = |z₁| × |z₂| = 0\nZero has no defined phase."
		else
			magnitude = "|z₃| = |z₁| × |z₂| = " *
				"$(round(a; digits=3)) × $(round(b; digits=3)) = " *
				"$(round(a*b; digits=3))"
			total = alpha + beta
			phase = "θ₃ = θ₁ + θ₂ = $(phase_label(alpha)) + " *
				"$(phase_label(beta)) = $(phase_label(total)) ≡ " *
				"$(phase_label(mod(total, 2pi))) (mod 2π)"
			magnitude * "\n" * phase
		end
	end
	Label(fig[5, 1:3], explanation; fontsize=21,
		  tellwidth=false, justification=:center)

	construction = lift(mode) do operation
		operation == :product ?
			"Dashed: z₁    Dotted: z₂    Solid: z₃    " *
			"Orange arc: θ₁    Blue arc: additional θ₂" :
			"Dashed: z₁    Dotted: z₂    Solid: z₃"
	end
	Label(fig[6, 1:3], construction; fontsize=17, tellwidth=false)

	fig
end

end # module EulerGraphics
