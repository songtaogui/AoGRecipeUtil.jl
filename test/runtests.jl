using Test
using AoGRecipeUtil
import Makie
import AlgebraOfGraphics as AoG
import CairoMakie

include("../examples/custom_recipe.jl")
using .CustomAoGRecipeExample

Makie.@recipe StyledDots (positions, responses) begin
    body_attributes(Makie.Scatter; exclude=(:color, :space, :model, :transformation))...
    dot_color = :red
    visible = true
end

Makie.convert_arguments(::Type{<:StyledDots}, positions::AbstractVector, responses::AbstractVector) = (positions, responses)
function Makie.plot!(plot::StyledDots)
    Makie.scatter!(plot, plot.positions, plot.responses; body_options(plot, Makie.Scatter;
        exclude=(:space, :model, :transformation), rename=(; color=:dot_color))...)
    return plot
end

AoGRecipeUtil.recipe_contract(::Type{<:StyledDots}) = RecipeContract(
    inputs=(InputRole(:positions; kind=:identifier), InputRole(:responses)),
    aesthetics=Dict(1 => :x, 2 => :y))

@testset "AoGRecipeUtil" begin
    @testset "Package boundary" begin
        @test !isdefined(AoGRecipeUtil, :AsteroG)
        @test !isdefined(AoGRecipeUtil, :HypothesisTestsExtra)
        @test !isdefined(AoGRecipeUtil, :CellTable)
        @test !isdefined(AoGRecipeUtil, :SplitTile)
    end
    @testset "Contracts" begin
        @test validate_recipe(OffsetDots)
        @test validate_recipe(OffsetDots, [1, 2], [3., 4.])
        @test !recipe_mergeable(OffsetDots)
        @test recipe_aesthetics(OffsetDots)[1] == AoG.AesX
        @test recipe_aesthetics(OffsetDots)[:color] == AoG.AesColor
        @test isempty(recipe_defaults(OffsetDots))
        @test occursin("preserve", describe_recipe(OffsetDots))
        @test_throws ArgumentError validate_recipe(OffsetDots, [1], [2., 3.])
        @test_throws ArgumentError validate_recipe(OffsetDots, [1], [NaN])
        @test_throws ArgumentError validate_recipe(OffsetDots, [NaN], [1.])
        @test_throws ArgumentError validate_recipe(OffsetDots, [1 + im], [1.])
        @test validate_recipe(StyledDots, [:first], [1.])
        @test_throws ArgumentError validate_recipe(StyledDots, [Inf], [1.])
        @test_throws ArgumentError validate_recipe(OffsetDots, [missing], [1.])
        @test_throws ArgumentError validate_recipe(OffsetDots, [1])
        @test_throws ArgumentError validate_recipe(Int)
        @test_throws ArgumentError InputRole(:bad; kind=:guess)
        @test_throws ArgumentError RecipeContract(inputs=(InputRole(:first),), aesthetics=Dict(2 => :x))
        @test_throws ArgumentError RecipeContract(inputs=(InputRole(:first),), aesthetics=Dict(1 => :bad))
        @test_throws ArgumentError RecipeContract(inputs=(InputRole(:first),), aesthetics=Dict(1 => :x), partition=:guess)
        @test_throws ArgumentError RecipeContract(inputs=(InputRole(:first),), aesthetics=Dict(1 => :x), legend=42)
        @test_throws ArgumentError RecipeContract(inputs=(InputRole(:first),), aesthetics=Dict(1 => :orientation => (; vertical=:x)))
        contract = RecipeContract(inputs=(InputRole(:first),),
            aesthetics=Dict(1 => :orientation => (; vertical=:x, horizontal=:y)), defaults=(; orientation=:vertical))
        @test recipe_aesthetics(contract)[1].second[:horizontal] == AoG.AesY
    end
    @testset "Shared categories" begin
        domain = CategoryDomain([20, 10]; order=[10, 20, 30])
        @test category_positions(domain, [20, 10, 20]) == [2., 1., 2.]
        @test category_positions(domain, Iterators.Stateful([20, 10, 20])) == [2., 1., 2.]
        @test category_ticks(domain) == ([1, 2, 3], ["10", "20", "30"])
        @test CategoryDomain([:b, :a, :b]).keys == [:b, :a]
        @test isempty(CategoryDomain([]).keys)
        @test_throws ArgumentError CategoryDomain([:first]; order=[:second])
        @test_throws ArgumentError CategoryDomain([:first]; order=[:first, :first])
        @test_throws ArgumentError CategoryDomain([missing])
        @test_throws ArgumentError CategoryDomain([NaN])
        @test_throws ArgumentError category_positions(domain, [40])
    end
    @testset "Native property forwarding" begin
        figure, axis, plot = styleddots([1., 2.], [2., 3.])
        @test Makie.to_color(first(plot.plots).color[]) == Makie.to_color(:red)
        plot.dot_color = :blue
        @test Makie.to_color(first(plot.plots).color[]) == Makie.to_color(:blue)
        plot.visible = false
        @test !first(plot.plots).visible[]
        @test_throws ArgumentError body_options(plot, Makie.Scatter; rename=(; absent=:dot_color))
        @test_throws ArgumentError body_options(plot, Makie.Scatter; rename=(; color=:absent))
        @test_throws ArgumentError body_options(plot, Makie.Scatter; rename=(; color="dot_color"))
        Makie.map!(identity, plot, [:dot_color], :forwarded_color)
        options = body_options(plot, Makie.Scatter; exclude=(:space, :model, :transformation),
            rename=(; color=:forwarded_color))
        @test options[:color][] == :blue
        plot.dot_color = :green
        @test options[:color][] == :green
        plot.visible = true
        mktempdir() do directory
            path = joinpath(directory, "forwarding.png")
            CairoMakie.save(path, figure)
            @test filesize(path) > 0
        end
    end
    @testset "External recipe, legends, facets and named layers" begin
        table = (; group=["one", "two", "one", "two"], response=[1., 2., 3., 4.],
            treatment=["A", "B", "A", "B"], panel=["left", "left", "right", "right"])
        spec = AoG.data(table) * AoG.mapping(:group, :response, color=:treatment, col=:panel) *
            named_layer(:observations) * AoG.visual(OffsetDots) * AoG.subvisual(:observations, markersize=12)
        @test spec isa AoG.Layer
        @test only(AoG.ProcessedLayers(spec).layers).label == :observations
        grid = AoG.draw(spec)
        @test length(grid.grid) == 2
        for entry in grid.grid
            plots = filter(plot -> plot isa OffsetDots, entry.axis.scene.plots)
            @test !isempty(plots)
            @test all(plot -> plot.markersize[] == 12, plots)
        end
        figure, axis, plot = offsetdots([1., 2.], [2., 3.])
        plot.offset = 0.5
        @test plot.shifted_positions[] == [1.5, 2.5]
        Makie.update!(plot, [1., 2., 3.], [4., 5., 6.])
        @test plot.shifted_positions[] == [1.5, 2.5, 3.5]
        mktempdir() do directory
            for (name, drawing) in (("aog", grid), ("native", figure))
                path = joinpath(directory, "$name.png")
                CairoMakie.save(path, drawing)
                @test filesize(path) > 0
            end
        end
    end
end
