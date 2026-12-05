module Utils

using CSV
using JSON
using DataFrames
using Dates
using JuMP: JuMP
using SDDP: SDDP

using ..Lab

include("validation-utils.jl")
include("schema.jl")
include("assertion.jl")
include("units.jl")
include("variable-units.jl")
include("reading-utils.jl")
include("stochasticprocess-utils.jl")

export __validate_keys!,
    __validate_key_types!,
    __validate_kind_params_keys!,
    __validate_file!,
    __validate_directory!,
    __parse_as_type!,
    __try_conversion!,
    read_jsonc,
    read_csv,
    __kind_factory!,
    __single_object_factory,
    __dataframe_to_dict,
    __validate_required_default_values!,
    __node2season,
    __lagged_season,
    FieldRule,
    FieldConstraint,
    validate_schema!,
    assert_keys,
    assert_types!,
    assert_unique,
    positive,
    non_negative,
    in_range,
    in_range_exclusive,
    greater_than,
    less_than,
    non_empty,
    matches,
    # Units and variable units registry
    PhysicalUnit,
    MW,
    MWh,
    HM3,
    M3_PER_S,
    DOLLAR_PER_MWH,
    DOLLAR,
    HOURS,
    DIMENSIONLESS,
    UnitConversion,
    UNIT_CONVERSIONS,
    VariableUnitInfo,
    VARIABLE_UNITS_REGISTRY,
    get_variable_unit,
    get_coefficient_magnitude_report,
    compute_model_magnitudes
end
