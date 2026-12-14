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
export Tensor, ⊗, ↑, kpow, ident, isclose, ishermitian, isunitary, ispermutation, format_complex

# Reexport States:
export State, ket, bra, isket, isbra, qubit, phase, prob, proborder, nbits, bits2str, bits, index,
		off, on, OFF, ON, basis, bitket, density

# Reexport Operators:
export Operator, ∘, ishermitian, isunitary, projector, trace, nbits, ctrl, s_x, s_y, s_z,
		g_Not, g_X, g_Y, g_Z, g_Id, g_Rx, g_Ry, g_Rz, g_Rk, g_S, g_T, g_U1, g_V, g_Yroot, g_H,
		c_Not, c_Not0, cc_Not, g_Toffoli, g_Swap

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