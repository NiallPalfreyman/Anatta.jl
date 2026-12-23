#==============================================================================#
# TensorsGraphics.jl - Geometric illustrations of matrix transformations
# Includes Tensors.jl; requires GLMakie.
#==============================================================================#
module TensorsGraphics

using GLMakie
include("Tensors.jl")
using .Tensors

export show_transformation

#==============================================================================#
# Geometric curves: each curve is a 2 x N matrix of Cartesian coordinates.
#==============================================================================#
function curve(f, ts)
    hcat((Float64[f(t)...] for t in ts)...)
end

function yummy()
    ts = range(0, 2pi; length=121)
    face   = curve(t -> (0.85cos(t), 0.85sin(t)), ts)
    eye    = curve(t -> (-0.3+0.12cos(t), 0.25+0.15sin(t)), ts)
    wink   = [-0.03 0.17 0.38; 0.27 0.36 0.26]
    mouth  = curve(t -> (0.36cos(t), -0.13+0.25sin(t)), range(pi, 2pi; length=61))
    tongue = curve(t -> (0.19+0.13cos(t), -0.31-0.19sin(t)), range(0, pi; length=61))
    [(face,:goldenrod,4), (eye,:midnightblue,3), (wink,:midnightblue,4),
     (mouth,:darkred,4), (tongue,:deeppink,4)]
end

points(P) = [Point2f(Float32(P[1,j]), Float32(P[2,j])) for j in axes(P,2)]

#------------------------------------------------------------------------------
"""Draw a coordinate grid, basis vectors and Yummy transformed by A."""
function draw_transformation!(ax, A, features)
    for c in -2:0.5:2
        lines!(ax, points(A * [-2.0 2.0; c c]); color=:grey80)
        lines!(ax, points(A * [c c; -2.0 2.0]); color=:grey80)
    end
    for (v, color) in (([1.0,0.0],:royalblue), ([0.0,1.0],:forestgreen))
        w = A*v
        lines!(ax, [Point2f(0,0),Point2f(Float32(w[1]),Float32(w[2]))]; color, linewidth=4)
        scatter!(ax, [Point2f(Float32(w[1]),Float32(w[2]))]; color, markersize=12)
    end
    for (feature, color, width) in features
        lines!(ax, points(A*feature); color, linewidth=width)
    end
end

#------------------------------------------------------------------------------
"""
    show_transformation(A; title="Matrix transformation")

Show the original and transformed Yummy with coordinate grids and basis vectors.
The slider interpolates matrices as A(t) = (1-t)I + tA. For a rotation this
interpolation need not itself be a rotation.
"""
function show_transformation(A::AbstractMatrix{<:Real}; title="Matrix transformation")
    size(A) == (2,2) || throw(DimensionMismatch("Expected a 2x2 matrix"))
    all(isfinite, A) || throw(ArgumentError("Matrix entries must be finite"))

    M = Float64.(A)
    E = ident(1)
    extent = max(2.5, 2.3*maximum(sum(abs,M; dims=2)))
    fig = Figure(size=(1050,600))
    ax1 = Axis(fig[1,1]; title="Original Yummy", xlabel="x", ylabel="y",
               aspect=DataAspect(), limits=(-extent,extent,-extent,extent))
    ax2 = Axis(fig[1,2]; title, xlabel="x", ylabel="y",
               aspect=DataAspect(), limits=(-extent,extent,-extent,extent))
    features = yummy()
    draw_transformation!(ax1, E, features)

    slider = Slider(fig[2,1:2]; range=0:0.01:1, startvalue=1.0)
    Label(fig[3,1:2], "t: 0 = identity; 1 = chosen matrix")
    transformed(P) = lift(t -> points(((1-t)*E + t*M)*P), slider.value)

    for c in -2:0.5:2
        lines!(ax2, transformed([-2.0 2.0; c c]); color=:grey80)
        lines!(ax2, transformed([c c; -2.0 2.0]); color=:grey80)
    end
    for (v, color) in (([1.0,0.0],:royalblue), ([0.0,1.0],:forestgreen))
        endpoint = lift(t -> ((1-t)*E + t*M)*v, slider.value)
        segment = lift(w -> [Point2f(0,0),Point2f(Float32(w[1]),Float32(w[2]))], endpoint)
        tip = lift(w -> [Point2f(Float32(w[1]),Float32(w[2]))], endpoint)
        lines!(ax2, segment; color, linewidth=4)
        scatter!(ax2, tip; color, markersize=12)
    end
    for (feature, color, width) in features
        lines!(ax2, transformed(feature); color, linewidth=width)
    end
    fig
end

#==============================================================================#
# Demonstration
#==============================================================================#
"""Demonstrate rotation, reflection, scaling and shear using Yummy."""
function demo()
    examples = (
        ("Rotation (60 degrees)", [cos(pi/3) -sin(pi/3); sin(pi/3) cos(pi/3)]),
        ("Reflection", [1.0 0.0; 0.0 -1.0]),
        ("Scaling", [1.5 0.0; 0.0 0.6]),
        ("Shear", [1.0 0.8; 0.0 1.0])
    )
    for (name, A) in examples
        println("\n", name, ":\n", pretty(A))
        display(show_transformation(A; title=name))
        readline()
    end
    nothing
end

end # module TensorsGraphics