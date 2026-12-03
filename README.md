<p align="center">
  <img src="images/laymina-logo.png" alt="Laymina logo" width="160">
</p>

# Laymina

Laymina is a graph layout engine for Pharo. You describe a graph (nodes with their extents, edges between them, nodes holding other nodes), choose a layout for the graph and for each box in it, and Laymina computes where every node goes and how every edge is routed. The engine knows nothing about graphics: an adapter draws the result with [Bloc](https://github.com/pharo-graphics/Bloc), and a studio lets you try every layout and its parameters on sample graphs.

![The classes of Monticello laid out in layers with LmSugiyamaLayout and drawn with Bloc](images/sugiyama-monticello.png)

*The classes of Monticello that reference each other, laid out in layers like Graphviz's dot does: network simplex layering, median and transpose crossing reduction, Brandes-Köpf coordinates. Run `LmBlocGraphBuilder exampleSugiyamaBeforeAndAfter` to compare with the first version of the layout.*

## Loading

Laymina is developed for Pharo 15.

```smalltalk
Metacello new
	baseline: 'Laymina';
	repository: 'github://pharo-graphics/Laymina:master/src';
	load
```

This loads everything (the `default` group). To load only a part, pass a group to `load:`:

| Group | Packages | Needs |
|---|---|---|
| `Core` | `Laymina`: the graph, the layouts, the routers and the layout result | nothing beyond the Pharo kernel |
| `BlocAdapter` | `Laymina-Bloc`: draws a laid out graph with Bloc | Bloc v3.1.0, loaded by the baseline |
| `Studio` | `Laymina-Spec2`: the layout studio | Spec2, which comes with Pharo |
| `Tests` | the tests of the three packages above | |

```smalltalk
Metacello new
	baseline: 'Laymina';
	repository: 'github://pharo-graphics/Laymina:master/src';
	load: 'Core'
```

## Getting started

### The layout studio

Open it from the World menu (*Tools > Laymina layout studio*) or with:

```smalltalk
LmLayoutStudioPresenter new open
```

Choose a layout on the left and a sample size (small, medium, large, or nested: boxes holding nodes). Every parameter of the layout, the settings of the graph (edge routing, padding, edge weight and minimum length) and, in the nested sample, the layout of each box can be changed; the drawing follows at once, with its time and measures (crossings, bends, edge length, area). Hovering a node highlights it with its neighbors.

### Drawing a graph with Bloc

```smalltalk
| builder space |
builder := LmBlocGraphBuilder new.
builder nodes: Magnitude withAllSubclasses.
builder edgesFrom: #superclass.
builder layout: (LmTreeLayout new
		 orientation: #leftRight;
		 yourself).
space := BlSpace new.
space root addChild: builder build.
space show
```

`LmBlocGraphBuilder` has many examples, one per layout (`exampleTree`, `exampleSugiyama`, `exampleForceLarge`, `exampleNestedLayouts`…); run them from a browser.

### Layouts

Around a focus node, automatic, balloon tree, circle, circle around a node, cluster tree (dendrogram), components, concentric rings ranked by a value, conditional, flow, force, force in a rectangle, grid, horizontal and vertical lines, indented tree, layered (Sugiyama), line at an angle, mind map, non-layered tree, oval, radial tree, random, rectangle packing, stress (Kamada-Kawai), tree (Reingold-Tilford) and treemap.

Any node holding other nodes is a box with a layout of its own (`LmNode>>layout:`), so layouts nest at any depth; a box may also inherit the layout of its parent. The class comment of each layout explains its parameters, its design and the references it follows.

By default each box is laid out alone, so an edge from outside to a node inside a box is drawn but does not place anything. With `LmSugiyamaLayout>>clusters:` set to true, nested boxes laid out in layers become clusters, as dot's `subgraph cluster`: the nodes of all boxes share one set of layers, edges into a box place its nodes, the members of a box stay together in every layer and boxes do not overlap. Boxes under another layout stay boxes laid out alone. Run `LmBlocGraphBuilder exampleSugiyamaClustersOffAndOn` to compare, or pick the Nested sample of the layered layout in the studio.

## Acknowledgments

Laymina is built on the shoulders of giants. Its layouts implement algorithms that other people invented, published and refined, and they follow libraries that solved these problems before us. We use this knowledge; we did not invent it. The class comment of each layout cites what it follows, and this section gathers those credits.

### Libraries

- **[Roassal](https://github.com/pharo-graphics/Roassal)**, the visualization engine of Pharo (Alexandre Bergel and its contributors), whose layouts Laymina started from. Many of its ideas and names are Roassal's: the flow, conditional, treemap and rectangle packing layouts, force layouts starting from another layout and kept in a rectangle, sort blocks, the edge builders. Laymina separates them from the graphics so that they can be used, tested and tuned on their own.
- **[Graphviz](https://graphviz.org)** and its **dot** layout, the model of the layered layout: network simplex layering, weighted median crossing reduction with transposition, edge weights and minimum lengths, orientations (rankdir).
- **[GraphDrawing](https://github.com/renatav/GraphDrawing)**, the graph drawing library of Renata Vaderna: the rules of the automatic layout (its layout picker), the circle around a node, the balloon tree, the crossing optimization of the circle layout and the choice of Kamada-Kawai for small graphs. Through it, **[Prefuse](https://github.com/prefuse/Prefuse)** (the balloon tree) and **[JUNG](https://github.com/jrtom/jung)** (Kamada-Kawai).
- **[d3-force](https://github.com/d3/d3-force)** by Mike Bostock: springs weighted by the degree of their ends.

### Research

The layouts implement the following work; any error in our implementation is ours.

- **Layered layout**: K. Sugiyama, S. Tagawa, M. Toda, *Methods for visual understanding of hierarchical system structures*, IEEE Transactions on Systems, Man, and Cybernetics, 1981 (the framework and the barycenter heuristic). E. Gansner, E. Koutsofios, S. North, K.-P. Vo, *A technique for drawing directed graphs*, IEEE Transactions on Software Engineering, 1993 (dot: network simplex layering, weighted median and transposition). P. Eades, X. Lin, W. F. Smyth, *A fast and effective heuristic for the feedback arc set problem*, Information Processing Letters 47, 1993 (cycle removal). P. Eades, N. Wormald, *Edge crossings in drawings of bipartite graphs*, Algorithmica, 1994 (the median heuristic). U. Brandes, B. Köpf, *Fast and simple horizontal coordinate assignment*, Graph Drawing 2001, with U. Brandes, J. Walter, J. Zink, *Erratum: Fast and simple horizontal coordinate assignment*, 2020 (coordinates).
- **Trees**: E. Reingold, J. Tilford, *Tidier drawings of trees*, IEEE Transactions on Software Engineering, 1981. J. Walker, *A node-positioning algorithm for general trees*, Software: Practice and Experience, 1990. A. van der Ploeg, *Drawing non-layered tidy trees in linear time*, Software: Practice and Experience 44(12), 2014 (non-layered tree).
- **Force-directed placement**: P. Eades, *A heuristic for graph drawing*, Congressus Numerantium, 1984 (springs). T. Fruchterman, E. Reingold, *Graph drawing by force-directed placement*, Software: Practice and Experience, 1991 (repulsion and cooling). J. Barnes, P. Hut, *A hierarchical O(N log N) force-calculation algorithm*, Nature, 1986 (the quadtree approximation).
- **Stress**: T. Kamada, S. Kawai, *An algorithm for drawing general undirected graphs*, Information Processing Letters, 1989. E. Gansner, Y. Koren, S. North, *Graph drawing by stress majorization*, Graph Drawing 2004.
- **Circle**: M. Baur, U. Brandes, *Crossing reduction in circular layouts*, Graph-Theoretic Concepts in Computer Science (WG) 2004.
- **Treemap**: B. Shneiderman, *Tree visualization with tree-maps: 2-d space-filling approach*, ACM Transactions on Graphics, 1992. M. Bruls, K. Huizing, J. J. van Wijk, *Squarified treemaps*, Data Visualization 2000.

## License

See [LICENSE](LICENSE).
