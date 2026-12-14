#=======================================================================================#
"""
	Queenie

This is the central organising module of Queenie the Quantum Computer. It makes available
the basic mathematical structures and operations that underpin quantum computation:
Tensors, States, Operators, Gates and Circuits.

Author: Niall Palfreyman, 11/11/2026
"""
module Queenie

# Reexport Tensors:
export	Tensor, ⊗, ↑, kpow, ident, isclose, format_complex, pretty_tensor,
		ishermitian, isunitary, ispermutation

# Reexport States:
export	State, ket, bra, qubit, basis, bitket, isket, isbra,
		off, on, OFF, ON,
		nbits, prob, phase, proborder, bits, amps,
		bix2str, index, tuple2view

# Reexport Operators:
export	Operator,
		nbits, trace,
		g_Id, g_X, g_Y, g_Z, s_x, s_y, s_z, g_H,
		g_Rx, g_Ry, g_Rz

# Export Queenie operations:
export optest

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

"Demonstrate the effects of rotation between axis orientations."
function explore_bases()
	psi = ON
	println( "Initial state: $psi")

	op = g_H()
	psi = op(psi)
	println( "Result after applying Hadamard gate:")
	show( psi)

	
end

"Demonstrate how to apply an Operator to a bit-defined ket-State."
function demo()
	psi = bitket("101")
	opr = (g_H() ∘ g_X() ∘ g_Y() ∘ g_Z())			# I.e.: g_Z() * g_Y() * g_X() * g_H()
	optest( opr, psi, 2)
end

end		# ... of module Queenie