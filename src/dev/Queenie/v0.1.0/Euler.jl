#---------------------------------------------------------------
# This module implements the utilities required for study on
# the Bioprocess-informatics (BPI) degree programme at
# Weihenstephan-Triesdorf University of Applied Science (HSWT).
# Author: Niall Palfreyman, 12/1/2017.
#---------------------------------------------------------------
module BPIComplex
export
   plotz;

using Plots;

#---------------------------------------------------------------
# Plot the function f(z) over the complex domain (reDom x imDom)
# in steps of length Δ.
#---------------------------------------------------------------
function plotz(
      f = (z->z*im),                   # The complex function
      reDom = [-3,3], imDom = [-2,2],  # The complex domain
      Δ = 0.5                          # Grid spacing
   )
   # Set up complex domain of f:
   reDom = reDom[1]:Δ:reDom[2];
   imDom = imDom[1]:Δ:imDom[2];

   # Collect set of complex argument values:
   x = vec(repmat(reDom',length(imDom),1));
   y = vec(repmat(imDom, length(reDom),1));

   # Calculate fz = f(z) over domain:
   fz = f(complex(x,y));
   fz = Δ*fz/maximum(abs(fz));

   # ... and display the image f(z) over the range:
   display( quiver(x,y,
      quiver=(real(fz),imag(fz)),aspect_ratio=1)
   );

   return;
end;

#---------------------------------------------------------------
# Return a fixed-point expression: a Julia Expression fp whose
# value is equal to the expression fp itself:
# eval(fp) == fp !
#---------------------------------------------------------------
function tree( e::Expr, indent::Integer = 0)
   tab::String = "  ";

   if e.head == :call
      # Expression describes a function:
      println(tab^indent, e.args[1], '(');
      for a in e.args[2:end]
         tree(a,indent+1);
      end;
      println(tab^indent, ')');
   end;
end;

function tree( node, indent::Integer)
   tab::String = "  ";
   println( tab^indent, node);
end;

#---------------------------------------------------------------
# Return a fixed-point expression: a Julia Expression fp whose
# value is equal to the expression fp itself:
# eval(fp) == fp !
#---------------------------------------------------------------
function bp0151FixedPoint()::Expr
   replicate(x) = :($x($x));
   return (replicate(replicate));
end;

#---------------------------------------------------------------
# Return the Gödel sentence: a Julia Expression which asserts
# its own unprovability!
#---------------------------------------------------------------
function bp0151Goedel()::Expr
   goedel(x) = :(isUnprovable($x($x)));
   return (goedel(goedel));
end;

#---------------------------------------------------------------
# Return a Turing program: a Julia Expression which asserts
# its own finite termination iff it never terminates!
#---------------------------------------------------------------
function bp0151Turing()::Expr
   halting = (rand() > 0.5);
   halts(x) = halting;
   turing(x) = begin
      prog = :($x($x));
      if halts(prog)
         println("Program halts: running it ...");
         return eval(z);
      else
         println("Program loops forever: halting now.");
         return ":-)";
      end
   end;
   return :(turing(turing));
end;

end # of module HSWTBPI
