
function __list_test_files(test_dir)
    test_files = Vector{String}()

    for (root, dirs, files) in walkdir(test_dir)
        for file in files
            # `.jl` only: coverage runs leave `test-*.jl.<pid>.cov` files next to them
            if startswith(file, "test-") && endswith(file, ".jl")
                push!(test_files, joinpath(root, file))
            end
        end
    end

    return test_files
end
