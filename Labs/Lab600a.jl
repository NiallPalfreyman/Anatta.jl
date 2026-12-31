#========================================================================================#
# Laboratory 600: The Stern-Gerlach puzzle
# Subject 6: Quantum Computation; prototype v0.5 (API verification pending)
#
# Author: Niall Palfreyman, 28/12/2026
#========================================================================================#
let
[
	Activity(
		"""
        Hi! Welcome to Anatta Subject 6:
            Quantum computing - Simple stories can generate complex structures!
        
        Please keep Script 600 open beside your Julia REPL. We shall work with Queenie,
		our very own Quantum Computer, but first we must copy her source files into your
		Anatta home directory. At the Julia prompt, enter `home()` to move to your home
		directory, and then enter:

			setup("Queenie")

		You should now see that a new Development/Queenie subdirectory has appeared in your
		home directory. You can check out the code in VS Code's file explorer if you wish.
		Nothing needs to be edited yet. When you have found the directory, enter `reply()`.
		""",
		"If Queenie is unavailable, check that your local Anatta source contains src/Development/Queenie.",
		x -> x === true
	),
	Activity(
		"""
		Now turn to section 1 of Script 600, and read the description of the yellow sodium flame.
		Write down one possible explanation of the restricted colours.
		You do not need to be right. Come back here when you have written it.
		Enter `reply()` to continue.
		""",
		"The question is about why atoms emit particular colours, not every colour.",
		x -> x === true
	),
	Activity(
		"""
		Read section 2 of Script 600. Imagine that you are sending silver
		atoms through the magnet. Draw your prediction before reading the
		observed result. Then compare the two. What do you make of the
		difference? Write one question of your own.

		Enter `reply(true)` when you are ready to continue.
		""",
		"You can predict a continuous spread, two spots or something else. Explain why.",
		x -> x === true
	),
	Activity(
		"""
		Read section 3 and look at Figure 1. Follow the path of 100 atoms:
		first keep +z, then keep +x, then leave both final z exits open.
		Write how many atoms you expect at each exit. Explain which group
		you use as the denominator when you say 'half'.

		Enter `reply(true)` when you have made your prediction.
		""",
		"Track 100 -> 50 -> 25 -> approximately 12 or 13 in each final exit.",
		x -> x === true
	),
	Activity(
		"""
		Let's prepare to run Queenie. In the Julia REPL, first inspect the
		files you copied. Enter:

			home()
			readdir(joinpath(pwd(), "Development", "Queenie"))

		Look for States.jl and Operators.jl. In VS Code, open those files
		and look for their `module` and `export` declarations. This tells us
		which names Queenie makes available.

		For this prototype, the exact module-loading commands still need
		verification against the current Queenie sources. Do not guess an
		include order. Record what you find and enter `reply(true)`.
		""",
		"The next revision will replace this inspection step with tested loading commands.",
		x -> x === true
	),
	Activity(
		"""
		Queenie represents the +z state by OFF. The Hadamard gate g_H()
		can turn that into the +x state. Once Queenie is loaded, our first
		three calculations will be:

			probability(OFF, 1)
			probability(g_H()(OFF), 1)
			probability(g_H()(OFF), 2)

		The expected ideal probabilities are 1, 1/2 and 1/2. These are
		predictions for two possible outcomes, not simulated atom paths.
		Do not enter these until the module-loading instructions have been
		verified for your installed Queenie version.

		Compare the meaning of these numbers with your diagram. Record
		one question for our lecture. Enter `reply(true)` when finished.
		""",
		"Compare the first z measurement with the two outcomes after an x preparation.",
		x -> x === true
	)
]

end