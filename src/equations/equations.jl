
abstract type AbstractMomentEquations{NDIMS, NVARS, NMOMENTS} <:
              Trixi.AbstractEquations{NDIMS, NVARS} end

"""
    eachmoment(equations::AbstractMomentEquations)
    
Return an iterator over the indices that specify the location in relevant data structures
for the moments in `AbstractMomentEquations`. 
"""
@inline function eachmoment(equations::AbstractMomentEquations) #RP: gives the level of the equations, i.e., N, keep it for 2D, since it is used to get N and no tth enumber of unknown moments
    Base.OneTo(nmoments(equations))
end

"""
    nmoments(equations::AbstractMomentEquations)

Retrieve the number of moments from an equation instance of the `AbstractMomentEquations`.
"""
#RP: we onlyu want one function for the 1D and 2D case
@inline function nmoments(::AbstractMomentEquations{NDIMS, NVARS, NMOMENTS}) where {NDIMS,
                                                                                    NVARS,
                                                                                    NMOMENTS
                                                                                    }
    if NDIMS == 1
        NMOMENTS
    else
        NMOMENTS ÷  2    #RP: we need the value of n_moments = NMOMENTS / 2
        #RS: expected Int64, got a value of type Float64 so changed to ÷ instead of / to get an integer value
    end
end

#include("shallow_water_linearized_moments_1d.jl")
#include("shallow_water_moments_1d.jl")

#RS: include 2d linearized equations
include("shallow_water_linearized_moments_2d.jl")
#RP: include 2d equations
include("shallow_water_moments_2d.jl")

