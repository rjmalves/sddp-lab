
function __list_test_files(test_dir)
    test_files = Vector{String}()

    for (root, dirs, files) in walkdir(test_dir)
        for file in files
            if startswith(file, "test-") && endswith(file, ".jl")
                push!(test_files, joinpath(root, file))
            end
        end
    end

    return test_files
end

function __remove_key(d, k)
    out = copy(d)
    return delete!(out, k)
end

function __modif_key(d, k, v)
    out = copy(d)
    out[k] = v
    return out
end

# Deep copy: constructors replace nested dicts with built objects in place, so a
# shallow copy would let one test corrupt the shared fixture used by the next.
function __renew(d)
    return (deepcopy(d), CompositeException())
end

# True when any exception collected in `e` mentions `needle`.
function __has_error(e::CompositeException, needle::AbstractString)::Bool
    return any(x -> occursin(needle, sprint(showerror, x)), e.exceptions)
end
