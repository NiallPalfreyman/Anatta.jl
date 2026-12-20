#=======================================================================================#
"""
	Queenie

This is the central organising module of Queenie the Quantum Computer. It makes available
the basic mathematical structures and operations that underpin quantum computation:
Tensors, States, Operators, Gates and Circuits.

Author: Niall Palfreyman, 11/11/2026
"""
module Queenie

# Re-export Tensors:
export	Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
		ishermitian, isunitary, ispermutation

# Re-export States:
export	State, DensityState, ket, bra, qubit, basis, bitket, off, on, OFF, ON,
		isket, isbra, nbits, amps, normalise, normalise!, isnormalised,
		density, mixture, purity, probability, prob, phase, proborder,
		bitindex, bitstring, decindex, basislabel, tensorview, statefromtensor

# Reexport Operators:
export Operator, GateApplication, GateSequence, GateParallel, apply!, matrix,
	   trace, projector, ▷, rotation, g_Id, g_X, g_Y, g_Z, g_Not,
	   s_x, s_y, s_z, g_H, g_Rx, g_Ry, g_Rz, g_Swap,
	   c_Not, c_Not0, cc_Not, g_Toffoli, ctrl, demo, test

# Export Queenie operations:
export optest, bell_state, ghz_state

# Imports:
include( "Operators.jl")
using .Operators

#=======================================================================================#
# Module operations:
#-----------------------------------------------------------------------------------------
"""
	optest

Test an Operator on an arbitrary State.
"""
function optest( op::Operator, stt::State, namps::Int=1)
	n_bits = nbits(stt)
	argidx = proborder(stt)[1:namps]
	argsig = stt[argidx]
	argprb = prob.(argsig)
	argstr = collect(zip( bits2str.(bits.(argidx, n_bits)), argprb))
	imgstt = op(stt)
	imgidx = proborder(imgstt)[1:namps]
	imgsig = imgstt[imgidx]
	imgprb = prob.(imgsig)
	imgstr = collect(zip( bits2str.(bits.(imgidx, n_bits)), imgprb))
	println( replace( "Operator maps $argstr :-> $imgstr.", "\"" => ""))
end

"Test an Operator on a bit-defined ket-State."
function optest( op:: Operator, bitstr::String, namps::Int=1)
	optest( op, bitket(bitstr), namps)
end

#-----------------------------------------------------------------------------------------
"Demonstrate the effects of rotation between axis orientations."
function explore_bases()
	psi = ON
	println( "Initial state: $psi")

	op = g_H()
	psi = op(psi)
	println( "Result after applying Hadamard gate:")
	show( psi)
end

#------------------------------------------------------------------------------
"""
Construct one of the four Bell states from bits a and b (drawn from {0,1})
"""
function bell_state( a::Int=0, b::Int=0)
	a in [0,1] && b in [0,1] || throw(ArgumentError("Arguments must be integer bits."))

	psi = bitket("$a$b")
	(g_H() ▷ c_Not())(psi)
end

#------------------------------------------------------------------------------
"""
Construct the maximally entangled n-qubit Greenberger, Horne, Zeilinger state.
"""
function ghz_state( nbits::Int=3)
	ghz_circuit = g_H()
	for bit in 1:nbits-1
		ghz_circuit = ghz_circuit ▷ c_Not(bit,bit+1)
	end

	ghz_circuit(off(nbits))
end

end		# ... of module Queenie