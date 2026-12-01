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
export State, ket, bra, isket, isbra, qubit, ampl, phase, prob, maxprob, nbits, bits2str,
		off, on, OFF, ON, basis, bitket, density

# Reexport Operators:
export Operator, ∘, ishermitian, isunitary, projector, trace, nbits, ctrl, s_x, s_y, s_z,
		g_X, g_Y, g_Z, g_Id, g_Rx, g_Ry, g_Rz, g_Rk, g_S, g_T, g_U1, g_V, g_Yroot, g_H,
		c_Not, c_Not0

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

Test an Operator on a bit-defined ket-State.
"""
function optest( op:: Operator, bitstr::String)
	argstt = bitket(bitstr)
	argbits = bits2str(maxprob(argstt)[1])
	imgbits = bits2str(maxprob(op(argstt))[1])
	println( "Operator takes $argbits to the image $imgbits.")
end

end		# ... of module Queenie