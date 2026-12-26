#==============================================================================#
# StatesGraphics.jl - Visualising Queenie State amplitudes and probabilities
#
# Author: Niall Palfreyman, 25/12/2026
#==============================================================================#
module StatesGraphics
using GLMakie
include("States.jl")
using .States: State, ket, bitket, amps, nbits, isket, isnormalised, basislabel
export	plot_state, demo, test

#==============================================================================#
## PUBLIC INTERFACE
#==============================================================================#
#------------------------------------------------------------------------------#
## State: a complex amplitude for each computational basis configuration
#------------------------------------------------------------------------------#
"""plot_state(state::State; title="Quantum state", normalise=false)

Show a Queenie ket as real/imaginary amplitudes, probabilities and phases.
Supports 1-5 qubits. A zero amplitude has no defined phase.
"""
function plot_state(state::State; title="Quantum state", normalise=false)
    isket(state) || throw(ArgumentError("Expected a ket State"))

    a = ComplexF64.(amps(state))
    n = nbits(state)
    1 <= n <= 5 || throw(ArgumentError("Display supports 1-5 qubits"))

    all(z -> isfinite(real(z)) && isfinite(imag(z)), a) ||
        throw(ArgumentError("Non-finite amplitudes"))
    total = sum(abs2, a)
    total > 0 || throw(ArgumentError("Zero state"))
    if normalise
        a ./= sqrt(total)
    elseif !isapprox(total, 1; atol=1e-8, rtol=1e-8)
        throw(ArgumentError("State is not normalised; use normalise=true"))
    end

    N = length(a)
    x = collect(1:N)
    ticks = (x, [basislabel(i, n) for i in x])
    p = abs2.(a)
    phases = [p[i] < 1e-14 ? NaN : angle(a[i]) for i in x]

    fig = Figure(size=(max(950, 70N + 300), 850))
    Label(fig[1, 1], "$title: $n qubits, $N basis configurations", fontsize=22)
    ax1 = Axis(fig[2, 1], title="Complex amplitudes", ylabel="Amplitude", xticks=ticks)
    barplot!(ax1, x .- 0.19, real.(a); width=0.36, color=:steelblue, label="Real")
    barplot!(ax1, x .+ 0.19, imag.(a); width=0.36, color=:darkorange, label="Imaginary")
    hlines!(ax1, [0.0], color=:grey)
    axislegend(ax1)
    xlims!(ax1, 0.4, N+0.6)
    ax2 = Axis(fig[3, 1], title="Measurement probabilities |amplitude|²", ylabel="Probability", xticks=ticks)
    barplot!(ax2, x, p; width=0.7, color=:seagreen)
    ylims!(ax2, 0, 1.05)
    xlims!(ax2, 0.4, N+0.6)
    ax3 = Axis(fig[4, 1], title="Phase (undefined at zero amplitude)", xlabel="Basis configuration",
               ylabel="Radians", xticks=ticks, yticks=([-pi, 0, pi], ["-π", "0", "π"]))
    scatter!(ax3, x, phases; color=:purple, markersize=15)
    ylims!(ax3, -pi-0.2, pi+0.2)
    xlims!(ax3, 0.4, N+0.6)
    Label(fig[5, 1], "One quantum state assigns an amplitude to each basis configuration.")

    fig
end

#==============================================================================#
## PEDAGOGICAL DEMONSTRATIONS AND TESTS
#==============================================================================#
"""Demonstrate a basis ket, an equal superposition and phase variation."""
function demo(; display_figures=true)
    examples = (
        (bitket("011"), "Definite |011>"),
        (ket(fill(1/sqrt(8) + 0im, 8)), "Equal superposition"),
        (ket(ComplexF64[1, im, -1, -im, 1, im, -1, -im] ./ sqrt(8)), "Equal probabilities, different phases")
    )
    figures = map(examples) do (state, title)
        plot_state(state; title=title)
    end
    display_figures && foreach(display, figures)
    return figures
end

"""Check that the demo uses correctly normalised three-qubit States."""
function test()
    s = ket(ComplexF64[1, im, -1, -im, 1, im, -1, -im] ./ sqrt(8))
    @assert nbits(s) == 3 && isket(s) && isnormalised(s)
    @assert all(isapprox.(abs2.(amps(s)), 1/8))
    @assert angle(amps(s)[1]) != angle(amps(s)[2])
    @assert amps(bitket("011"))[4] == 1
    
    return true
end

end # module StatesGraphics