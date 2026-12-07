module Grades

using Statistics

export Student, report

abstract type Person end

struct Student <: Person
    name::String
    scores::Vector{Float64}
end

# The mean of a student's scores, or nothing.
average(s::Student) = isempty(s.scores) ? nothing : mean(s.scores)

function grade(score::Real)
    if score >= 90
        return 'A'
    elseif score >= 70
        return 'B'
    else
        return 'C'
    end
end

function report(students; io = stdout)
    total =
        sum(length(s.scores) for s in students) +
        length(students)
    for s in students
        try
            println(io, "$(s.name): $(grade(average(s)))")
        catch err
            err isa MethodError || rethrow()
            @warn "No scores" s.name
        finally
            flush(io)
        end
    end
    names = map(students) do s
        uppercase(s.name)
    end
    return total, names
end

end
