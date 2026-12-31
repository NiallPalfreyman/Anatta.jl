#========================================================================================#
# Laboratory 600: The Stern-Gerlach puzzle
# Subject 6: Quantum Computation
#
# Based on Niall Palfreyman's laboratory; collaborative revision, December 2026
#========================================================================================#
let
[
    Activity(
        """
        Hi! Welcome to Anatta Subject 6:
        Quantum computing - Simple stories can generate complex structures!

        I'm Ani! :) I'm looking forward to exploring some rather curious questions with you
        in this lab. We won't begin with complicated mathematics; rather, we'll start with a
        puzzle that concerned physicists during the 1920s.

        Keep Script 600 beside you as we work. It is where you can pause, make predictions,
        sketch ideas and write down questions. Here in Julia, we'll experiment with those
        ideas in practice.

        First, please read section 1 of Script 600. Write down your own thoughts about the
        yellow sodium light. You needn't be certain of your answer. When you're ready,
        enter reply() to continue our conversation here.
        """
    ),
    Activity(
        """
        Look briefly at section 2 of the script. Stern and Gerlach fired silver atoms through
        a magnetic field that was stronger in some places than in others. Imagine, just for
        a moment, that each atom behaves like a tiny bar magnet pointing in some direction.

        Look at the little arrows attached to the atoms in the script. They illustrate the
        classical idea that these particles possess an intrinsic property called magnetic
        moment. This is a classical model we can test, not a claim about what
        exists inside each atom.

        Given that these arrows point in many different directions, would you expect the
        non-uniform field to focus the beam sharply, or to smear it into a diffuse beam?
        reply() me whether you predict a smeared, or sharp, resulting beam.
        """,
        x -> x isa AbstractString && occursin("smear", lowercase(x))
    ),
    Activity(
        """
        Stern and Gerlach observed two distinct beams, not the smeared beam that our classical
        picture led us to expect. The measured z-component of the silver atom's
        spin has just two possible outcomes. This is a second example of
        quantisation, following the discrete energies suggested by sodium light.
        But it does not mean a tiny classical arrow always points UP or DOWN.

        A device that sorts a beam into two outcomes is called an analyser. We label
        the two outcomes +z and -z, or UP and DOWN. The letter z indicates that the
        non-uniform magnetic analyser separates the beam along the vertical z-axis direction. It
        doesn't necessarily mean that we have discovered an ordinary little arrow inside each
        atom, but merely that our experiment splits the beam along one axis.

        How does this result compare with your prediction beside Figure 1?
        Read Experiment A in section 3. In this experiment, we set up two z-analysers one
        after the other. Write down which final exit you expect and why. Then return here by entering reply().
        """
    ),
    Activity(
        """
        Now let's investigate Experiment A by using our Very Own Quantum Computer, Queenie! :)
        If you haven't set her up yet, enter these commands in your home directory:
            setup("Queenie")
            include("Development/Queenie/Queenie.jl")
            using .Queenie

        If you need help finding your home directory, ask ani().
        Enter reply() when Queenie is ready.
        """
    ),
    Activity(
        """
        We'll call the state of an atom that has passed through the +z exit UP.
        Similarly, we call the state prepared by the -z exit DOWN.

        Enter this one Julia command:
            z_survivors = UP

        z_survivors is called a State; it shows us the weights, or probabilities, of the UP and
        DOWN configurations in the beam exiting the z-analyser. The first weight indicates the
        probability that a random atom in the beam is in the UP (+z) configuration; the second
        weight indicates the probability that a random atom is in the DOWN (-z) configuration.

        What is the value of the weight does Queenie display for +z?
        """,
        x -> isapprox(x, 1.0; atol=1e-8)
    ),
    Activity(
        """
        So, after selecting +z, any second z measurement of an arbitrary atom's magnetic
        moment should again deliver +z with a probability of 1. Does that agree with your
        prediction for Experiment A in the script?

        If 100 atoms entered the first analyser, and about fifty leave its +z exit,
        about how many would you expect to leave the second +z exit? Reply with one number.
        """,
        x -> isapprox(x, 50.0; atol=5.0)
    ),
    Activity(
        """
        Now look at Experiment B in section 4. We change just one thing: between the two
        z-analysers we insert an x-analyser, and keep only its +x output, passing about
        half the silver atoms on to the final z-analyser. The x direction is perpendicular
        to z.

        Do you expect the last z-analyser to behave as it did in Experiment A?
        Write down your reasoning, then enter reply().
        """
    ),
    Activity(
        """
        Ready for the second experiment? First, let's prepare the +z survivors again.
        Enter this one command:
            z_survivors = UP

        Reply with the +z weight that Queenie displays.
        """,
        x -> isapprox(x, 1.0; atol=1e-8)
    ),
    Activity(
        """
        The middle x-analyser separates the beam into +x and -x paths. We block -x, and keep
        the +x survivors. We can perform this analysis within Queenie by applying an operation
        called a Hadamard Gate, created by the call g_H(). Apply the Hadamard gat now to our
        existing z_survivors:
            x_survivors = g_H()(z_survivors)

        Notice how applying the x-analyser changes the state of our simulated system. We will
        explore in a later lab how this works.

        What weight does Queenie display now for the UP (+z) outcome?
        """,
        x -> isapprox(x, 0.5; atol=1e-8)
    ),
    Activity(
        """
        The +x survivors now reach the final z-analyser. Let's ask Queenie what fraction will
        leave through its +z exit, that is, component 1 of x_survivors. Enter:
            result_B_plus = probability(x_survivors, 1)

        The index 1 in this call labels the first displayed outcome, UP. reply() me your result
        """,
        x -> isapprox(x, 0.5; atol=1e-8)
    ),
    Activity(
        """
        Now let's look at the other (-z) exit of that final z-analyser. Enter:
            result_B_minus = probability(x_survivors, 2)

        Here, the index 2 labels the DOWN outcome. reply() me the weight for the DOWN outcome.
        """,
        x -> isapprox(x, 0.5; atol=1e-8)
    ),
    Activity(
        """
        Suppose 100 atoms entered the first analyser. Around fifty would pass out through its
        +z exit, and around twenty-five would pass the next +x exit.

        About how many of those twenty-five would leave the final -z exit?
        Reply with one number, rounded to the nearest whole atom.
        """,
        x -> 12 <= x <= 13
    ),
    Activity(
        """
        Let's pause and compare. What was the probability of UP in Experiment A?
        What are the two probabilities in Experiment B? Notice which group of atoms
        we're counting each time.

        Write the comparison in section 5 of your script, and keep one question for
        our discussion. When you're ready, enter reply().
        """
    )
]

end