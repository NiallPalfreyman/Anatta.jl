#==============================================================================#
# OperatorsGraphics.jl - Bloch spheres and quantum circuit diagrams for Queenie
# Includes Operators.jl automatically; requires GLMakie.
#==============================================================================#
module OperatorsGraphics

using GLMakie
include("Operators.jl")
import .Operators
using .Operators: State, Operator, GateApplication, GateSequence, GateParallel,
                  amps, isket, isnormalised, nbits, OFF, ON, normalise,
                  g_X, g_Y, g_Z, g_H, g_Rx, g_Ry, g_Rz, g_Swap,
                  c_Not, c_Not0, cc_Not, g_Id, isclose, ⊗, ▷

export	bloch, show_bloch, show_rotation, show_circuit

#==============================================================================#
# Bloch geometry
#==============================================================================#
"""Bloch coordinates of a normalised single-qubit ket."""
function bloch(psi::State)
    isket(psi) && nbits(psi) == 1 && isnormalised(psi) ||
        throw(ArgumentError("bloch requires a normalised one-qubit ket"))
    v = amps(psi)
    [real(dot2(v, s.matrix * v)) for s in (g_X(), g_Y(), g_Z())]
end

dot2(v, w) = sum(conj.(v) .* w)
point3(v) = Point3f(Float32(v[1]), Float32(v[2]), Float32(v[3]))

#------------------------------------------------------------------------------#
function sphere!(ax)
    ts = range(0, 2pi; length=121)
    for z in (-0.75, -0.5, 0.0, 0.5, 0.75)
        r = sqrt(1-z*z)
        lines!(ax, [Point3f(r*cos(t), r*sin(t), z) for t in ts];
               color=:grey75, linewidth=1)
    end
    for phi in (0, pi/4, pi/2, 3pi/4)
        lines!(ax, [Point3f(sin(t)*cos(phi), sin(t)*sin(phi), cos(t))
                    for t in range(0, 2pi; length=121)]; color=:grey80)
    end
    for (v, col) in (([1,0,0],:royalblue), ([0,1,0],:forestgreen), ([0,0,1],:darkorange))
        lines!(ax, [point3(-1.15 .* v), point3(1.15 .* v)]; color=col, linewidth=2)
    end
end

function vector!(ax, v; color=:crimson, width=5)
    lines!(ax, [Point3f(0,0,0), point3(v)]; color, linewidth=width)
    scatter!(ax, [point3(v)]; color, markersize=15)
end

#------------------------------------------------------------------------------#
"""Draw the Bloch sphere and Bloch vector of a one-qubit pure state."""
function show_bloch(psi::State)
    b = bloch(psi)
    fig = Figure(size=(680,590))
    ax = Axis3(fig[1,1]; title="Bloch vector: $(round.(b; digits=3))",
               xlabel="X", ylabel="Y", zlabel="Z", aspect=:data)
    sphere!(ax)
    vector!(ax, b)
    fig
end

#------------------------------------------------------------------------------#
"""
    show_rotation(axis::Symbol, theta::Real)

Show how a Pauli matrix generates a rotation of a Bloch vector.
The unitary is R_k(theta) = cos(theta/2) I - i sin(theta/2) sigma_k.
For x and y the initial state is |0>; for z it is |+>, so motion is visible.
"""
function show_rotation(axis::Symbol, theta::Real)
    isfinite(theta) || throw(ArgumentError("Angle must be finite"))
    axis in (:x, :y, :z) || throw(ArgumentError("axis must be :x, :y or :z"))
    sigma, gate, psi = axis == :x ? (g_X(), g_Rx, OFF) :
                       axis == :y ? (g_Y(), g_Ry, OFF) :
                                    (g_Z(), g_Rz, normalise(OFF + ON))
    initial = bloch(psi)
    final = bloch(gate(theta)(psi))
    path = [point3(bloch(gate(t)(psi))) for t in range(0,theta; length=91)]
    fig = Figure(size=(1020,650))
    ax = Axis3(fig[1,1]; title="Rotation about $(uppercase(string(axis))) axis",
               xlabel="X", ylabel="Y", zlabel="Z", aspect=:data)
    sphere!(ax)
    vector!(ax, initial; color=:royalblue)
    lines!(ax, path; color=:purple, linewidth=4)
    vector!(ax, final; color=:crimson)
    Label(fig[1,2],
        "1. Pauli sigma_$(axis) is a matrix:\n$(sigma.matrix)\n\n" *
        "2. Build a rotation from it:\nR(theta) = cos(theta/2) I\n              - i sin(theta/2) sigma_$(axis)\n\n" *
        "3. Apply R(theta) to the spinor.\n" *
        "4. Compute the Bloch coordinates\n   <sigma_x>, <sigma_y>, <sigma_z>.\n\n" *
        "Angle = $(round(theta; digits=3)) radians\n" *
        "Initial = $(round.(initial; digits=3))\n" *
        "Final   = $(round.(final; digits=3))\n\n" *
        "Blue: initial   Red: final\nPurple: rotation path\n\n" *
        "The Pauli matrix is the generator;\nits exponential is the rotation.",
        justification=:left, halign=:left, valign=:center, tellwidth=true)
    fig
end

#==============================================================================#
# Circuit diagrams: each placed gate receives a time column.
#==============================================================================#
function gate_label(op::Operator)
    for (name, gate) in (("I",g_Id()), ("X",g_X()), ("Y",g_Y()),
                         ("Z",g_Z()), ("H",g_H()))
        isclose(op.matrix, gate.matrix) && return name
    end
    "U"
end

#------------------------------------------------------------------------------#
# Return (column, GateApplication) pairs and number of occupied columns.
function circuit_layout(ga::GateApplication)
    [(1,ga)], 1
end
function circuit_layout(op::Operator)
    circuit_layout(GateApplication(op, collect(1:nbits(op))))
end
function circuit_layout(gs::GateSequence)
    entries = Tuple{Int,GateApplication}[]
    offset = 0
    for step in gs.steps
        part, width = circuit_layout(step)
        append!(entries, [(offset+c,ga) for (c,ga) in part])
        offset += width
    end
    entries, offset
end
function circuit_layout(gp::GateParallel)
    entries = Tuple{Int,GateApplication}[]
    width = 0
    for branch in gp.branches
        part, count = circuit_layout(branch)
        append!(entries, part)
        width = max(width, count)
    end
    entries, width
end

#------------------------------------------------------------------------------#
# Identify the standard controlled-X and SWAP patterns without altering Operator.
function kind(ga::GateApplication)
    op = ga.op
    if nbits(op) == 2
        isclose(op.matrix, g_Swap().matrix) && return :swap
        isclose(op.matrix, c_Not().op.matrix) && return :cnot
        isclose(op.matrix, c_Not0().op.matrix) && return :cnot0
    elseif nbits(op) == 3
        isclose(op.matrix, cc_Not().op.matrix) && return :toffoli
    end
    :box
end

#------------------------------------------------------------------------------#
function box!(ax, x, y, name)
    poly!(ax, Rect2f(x-0.31,y-0.28,0.62,0.56); color=:aliceblue,
          strokecolor=:steelblue, strokewidth=2)
    text!(ax, x,y; text=name, align=(:center,:center), fontsize=17, color=:black)
end

#------------------------------------------------------------------------------#
"""
    show_circuit(c; n=nbits(c))

Draw a circuit from GateApplication, GateSequence, GateParallel or Operator.
Time increases left to right; qubit 1 is at the top. Unrecognised gates
are labelled U. Parallel branches share time columns.
"""
function show_circuit(c::Union{Operator,GateApplication,GateSequence,GateParallel}; n::Int=nbits(c))
    entries, width = circuit_layout(c)
    n >= 1 && n >= nbits(c) || throw(ArgumentError("Register too small"))
    fig = Figure(size=(max(720, 150*(width+1)), max(260, 100*n+90)))
    ax = Axis(fig[1,1]; title="Quantum circuit (left to right)", aspect=DataAspect())
    xlims!(ax, -0.6, width+0.7)
    ylims!(ax, 0.25, n+0.75)
    hidedecorations!(ax)
    hidespines!(ax)
    y(q) = n+1-q
    for q in 1:n
        lines!(ax, [-0.15,width+0.35], [y(q),y(q)]; color=:grey50, linewidth=2)
        text!(ax, -0.25,y(q); text="q$q", align=(:right,:center), fontsize=15)
    end
    for (col,ga) in entries
        t = ga.targets
        k = kind(ga)
        if k in (:cnot,:cnot0,:swap,:toffoli)
            lines!(ax, [col,col], [minimum(y.(t)),maximum(y.(t))];
                   color=:black, linewidth=2)
            if k == :swap
                for q in t
                    text!(ax,col,y(q); text="×", align=(:center,:center), fontsize=25)
                end
            else
                for q in t[1:end-1]
                    scatter!(ax, [Point2f(col,y(q))]; color=k==:cnot0 ? :white : :black,
                             strokecolor=:black, strokewidth=2, markersize=15)
                end
                box!(ax,col,y(t[end]),"X")
            end
        else
            # Generic multi-qubit gates are shown as one connected column of boxes.
            if length(t) > 1
                lines!(ax, [col,col], [minimum(y.(t)),maximum(y.(t))]; color=:steelblue)
            end
            for q in t
                box!(ax,col,y(q),gate_label(ga.op))
            end
        end
    end
    fig
end

#==============================================================================#
# Demonstration
#==============================================================================#
"""Introduce Pauli generators, Bloch rotations and a three-qubit circuit."""
function demo()
    println("Pauli generators and Bloch rotations")
    println("R_k(theta) = exp(-i theta sigma_k / 2)")
    println("           = cos(theta/2) I - i sin(theta/2) sigma_k")
    for axis in (:x,:y,:z)
        display(show_rotation(axis, pi/2))
        readline()
    end
    
    println("\nCircuit: parallel H and X, then controlled NOT, then Ry")
    circuit = (g_H()(1) ⊗ g_X()(3)) ▷ c_Not(1,3) ▷ g_Ry(pi/4)(2)
    display(show_circuit(circuit; n=3))
    nothing
end

end # module OperatorsGraphics
