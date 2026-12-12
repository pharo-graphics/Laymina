"
I lay out a directed graph in layers, the way dot does (the Sugiyama framework): every edge points the same way, from one layer to a later one, so the reader follows the flow of the graph. I suit dependencies, pipelines, call graphs, state machines and other directed graphs that are mostly acyclic. For undirected or very dense graphs prefer `LmForceLayout`; for trees, `LmTreeLayout` is more compact.

I run four phases, each one an object I hold and that can be replaced (see Implementation Notes), then let the router draw the edges along the bends I give. See `LmLayout` for what all layouts share.

## Examples

```
LmSugiyamaLayout exampleCompilerPipeline.
LmSugiyamaLayout exampleLeftRight.
LmSugiyamaLayout exampleLayerers.
LmSugiyamaLayout exampleCompactLayers
```

`LmBlocGraphBuilder exampleSugiyamaOrientations` and `LmBlocGraphBuilder exampleSugiyamaLeftRightLarge` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Every kind of edge is accepted.** An edge closing a cycle is laid out reversed, but its waypoints still go from its real source to its real target. A loop or a parallel edge does not change the layers; the router draws loops beside their node, inside its layer (right of it with layers as rows, below it with layers as columns), where `loopSize` keeps room, and fans parallel edges. Unconnected parts are laid out one by one and put side by side by an `LmComponentPacker`.
- **Long edges bend.** An edge crossing several layers goes through a dummy vertex in each one. Dummies take part in crossing reduction and get coordinates like nodes, so long edges avoid nodes. Each dummy gives the edge two waypoints, where it enters and leaves the band of its layer (as tall as the tallest node of the layer), so the edge crosses every layer straight and only runs aslant in the gaps between layers, as in dot; an end thinner than its layer gets a waypoint on the border of the band too (not with `compactsLayers`). Routers end the edges on the border facing the next layer (`LmRouter>>end:from:toward:for:in:`), never on a side: no edge runs over a node (`LmLayoutMetrics>>nodeCrossingsIn:`, 0 on every sample with polylines and splines). Use `LmPolylineRouter` to follow the waypoints; `LmStraightRouter` ignores them.
- **Phases are objects** so that better algorithms can replace the v1 ones without touching me, and so that each phase can be tested alone.
- **One direction of work.** The phases always lay out top-down. For `#leftRight` and `#rightLeft`, they get a level whose node extents are transposed, and the centers and bends are then mapped back; `#bottomUp` and `#rightLeft` mirror the result. Left to right suits graphs with many nodes on one layer and wide labels.
- **Deterministic.** Every phase follows the order of the nodes and edges in the graph and breaks ties by keeping the current order: the same graph always gives the same drawing. Changing the insertion order may change the drawing.
- **Clusters (experimental, backlog E11).** By default a compound node is an opaque box: an edge entering it from outside is routed but does not influence the layers. With `clusters` on, the nested containers that use a layered layout with `clusters` on too are laid out with me as one drawing: their nodes take part in my layers, and each box is drawn around its members (`LmLayout>>clusteredContainersBelow:`, `LmLayoutEngine>>layOutClustered:with:clusters:`).

```
   clusters off                      clusters on
                                           +---+
   +---+   +-B---------+                   | a |
   | a |   | +---+     |                   +---+
   +---+   | | c |     |                     |
     |     | +---+     |             +-B-----|-----+
     +-----|-->|       |             |     +---+   |
           |   v       |             |     | c |   |
           | +---+     |             |     +---+   |
           | | d |     |             |       v     |
           | +---+     |             |     +---+   |
           +-----------+             |     | d |   |
                                     |     +---+   |
   a and B share a layer;            +-------------+
   a -> c does not place B           a -> c puts c a layer below a
```

  A container under another layout stays an opaque box, laid out alone first; an edge to a node inside it is still drawn to that node. The members of a cluster are kept together in each layer (`LmLayering>>layerAt:put:`), sibling clusters take one order in all layers (`LmLayering>>settleClusterOrder`), and clusters are moved apart once the coordinates are known (`LmLayering>>separateClustersIn:gap:`), so they do not overlap; drawings are wider than dot's, which compacts clusters. Experimental: no cluster labels yet.
- **Limits of v1.** Crossing reduction is a heuristic and leaves some avoidable crossings.

## Usage

1. Users create me (`LmSugiyamaLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`, usually together with `LmGraph>>router:` set to an `LmPolylineRouter`.
2. My parameters, described by `parameters`:
	- `orientation`: `#topDown` (default), `#bottomUp`, `#leftRight` or `#rightLeft`, where edges point to; dot calls it rankdir.
	- `layerGap` (40): space between two layers, along the edges.
	- `nodeGap` (20): smallest space between two neighbors of a layer, nodes and bends alike.
	- `sweeps` (8): passes of crossing reduction; more passes may remove more crossings, 0 keeps the order of the graph.
	- `aspectRatio` (0): width / height to come close to by wrapping a long and thin drawing into chunks of layers side by side (`LmLayerWrapping`, ELK's graph wrapping); 0 does not wrap.
	- `modelOrder` (`#free`): `#given` keeps the nodes of each layer in the order of the graph (after `childrenSortBlock:`), `#previous` keeps the order they had in the result laid out from (`LmGraph>>computeLayoutFrom:`; ELK's model order and interactive mode); dummies stay free, and the order holds within each connected component. Also kept with `LmLayering>>keepInOrder:`.
	- `edgeOrder` (`#free`): `#outgoing` keeps the edges leaving each node left to right in the order they were added (dot's ordering=out), `#incoming` those entering it (ordering=in); `#free` lets crossing reduction reorder them. The first vertex of each edge in the next layer (the target, or the bend of a long edge) is kept in order by `LmLayering>>keepInOrder:`, which both crossing reducers obey (`instanceOutgoingEdgeOrder`). A node kept in order for one node is not kept in order for another (a node with two parents follows its first one), and edges reversed to break cycles count for the node they leave once reversed.
	- `maximumLayerWidth` (0, no limit): when positive, layers are built by `LmWidthBoundedLayerer` instead of my layerer, and components are wrapped in rows of that width (layers are columns, and the limit their height, for `#leftRight` and `#rightLeft`). Once coordinates are assigned, `LmLayerFitting` moves the vertices of each layer into the width, keeping their order: the drawing keeps within it (Packages and Monticello at half, a third or a fifth of their width), long edges get bends. Limit: a node with many children cannot fit, since the edges passing through the layers below it take room too; a layer wider than the limit is packed and the drawing is as wide as it (the large graph sample at a third of its width stays at 2830 instead of 2045, ten times taller). `narrowestWidthOf:` answers the narrowest width I reach for a level (one layout at width 1), the upper bound matching `LmGraphProfile>>minimumLayerWidthGap:concentrating:`: see `LmSugiyamaLayout exampleWidthBounds`.
	- `clusters` (false): lay out the nested containers that use a layered layout with clusters on as clusters of mine (see Design Rationale); experimental.
	- `compactsLayers` (false): move each node up toward the layer before, until it is `layerGap` below the nodes above it, instead of below the tallest node of that layer (`LmLayerCompaction`); edges get shorter where node heights differ, the layers are no longer straight rows, and every order and straight long edge is kept. Not with clusters.

```
   compactsLayers off             compactsLayers on
   +---+  +---+                   +---+  +---+
   | a |  | b |                   | a |  | b |
   +---+  |   |                   +---+  |   |
     |    |   |                     |    |   |
     |    +---+                   +---+  +---+
   +---+  +---+                   | c |    |
   | c |  | d |                   +---+  +---+
   +---+  +---+                          | d |
                                         +---+
```

	`groupBlock:` (a block answering the group of a model, nil for none; not a parameter) puts nodes in groups, as dot's group: an edge whose ends are in one group weighs a hundred times more in crossing reduction and is kept straight by coordinate assignment, which aligns a vertex with a grouped neighbor first (`LmLayering>>group:`, `instanceGroupedByPackage`).
	`childrenSortBlock:` (a block on two models, not a parameter) sorts the nodes before layering: each layer starts in that order and keeps it where crossing reduction finds no better one (Roassal's sort block).
3. Phases are chosen by name in the studio, as choice parameters (`cycleRemoval`, `layering`, `crossingReduction`, `coordinateAssignment`; the names are in the class-side phases protocol), or given as objects with `cycleRemover:`, `layerer:`, `crossingReducer:` and `coordinateAssigner:` (`instanceLongestPath` uses another layerer).
4. Each edge says how it wants to be laid out: `LmEdge>>weight:` (how hard I try to keep it short and straight) and `LmEdge>>minimumLength:` (how many layers it crosses at least).
5. `LmLayoutEngine` sends me `place:` once per container using me; I keep no state between two calls, so one instance can serve many containers.

	- `concentrates` (false): long edges with a common end share their bends, one dummy vertex per layer (`LmLayering>>concentrate`, dot's concentrate): a trunk that splits near the other ends. Drawings get narrower, with the same crossing points (`LmLayoutMetrics` counts each point once). Not with clusters.

```
   concentrates off               concentrates on
        [a]                            [a]
       / | \                            |
      |  |  |                           |
      |  |  |                         / | \
     [b][c][d]                      [b][c][d]
```

## Implementation Notes

The phases, in order, for each connected component:

1. **Cycle removal** (`LmDepthFirstCycleRemover`): a depth-first walk in node order reverses each edge leading back to a node being visited. The edges become acyclic. `LmGreedyCycleRemover` (`instanceGreedyCycleRemoval`) reverses fewer edges, with fewer bends but often more crossings.
2. **Layering** (`LmNetworkSimplexLayerer`, as dot): layers give the smallest total length of the edges, each counted as many times as its weight, every edge crossing at least its minimum length (network simplex). Shorter edges fill fewer layers with dummies, so fewer bends and crossings. `LmShortEdgesLayerer` (`instanceShortEdgesLayering`) moves nodes one at a time from the longest path layers of `LmLongestPathLayerer` (`instanceLongestPath`).
3. **Crossing reduction** (`LmMedianCrossingReducer`, as dot): `sweeps` down and up passes sort each layer by the weighted median position of the neighbors in the adjacent layer, then transpose neighbors that cross less the other way round; the order with the fewest crossings is kept. `LmBarycenterCrossingReducer` (`instanceBarycenter`, mean positions, no transpose) is two to four times faster but leaves more crossings on most graphs. `LmLayering` holds the layers and the dummies.
4. **Coordinates** (`LmBrandesKoepfCoordinateAssigner`): layers become rows `layerGap` apart, each as tall as its tallest node; in a row, nodes keep their order at least `nodeGap` apart. Vertices are aligned with a median neighbor into vertical blocks, so every long edge is a straight vertical line between its bends at both ends. `LmSimpleCoordinateAssigner` (`instanceSimpleCoordinates`, pulling each vertex toward the mean of its neighbors) is more compact, but long edges zigzag.

Costs: phases 1 and 4 are about linear in the size of the graph; network simplex makes a number of exchanges that grows with the graph, each about linear in its size; crossing counting is about E log V per pair of layers; transposing grows with the product of the degrees of neighbor vertices. A graph of a few hundred nodes is laid out in well under a second.

References: K. Sugiyama, S. Tagawa, M. Toda, Methods for visual understanding of hierarchical system structures, 1981 (the framework and the barycenter heuristic); E. Gansner, E. Koutsofios, S. North, K.-P. Vo, A technique for drawing directed graphs, 1993 (dot: network simplex layering, weighted median and transpose); U. Brandes, B. Köpf, Fast and simple horizontal coordinate assignment, 2001 (coordinates).

## Invariants and Assumptions

- Every edge that is neither a loop nor part of a broken cycle goes from a layer to a later one, in my orientation.
- Nodes of a layer do not overlap and are at least `nodeGap` apart; layers do not overlap, unless `compactsLayers` is on (then no two nodes overlap).

## Edge labels

An edge with a label (`LmEdge>>labelExtent:`) spans two layers at least, as in dot, and the bend in its middle takes the extent of the label, so that crossing reduction and coordinates keep room for it; the route puts the label there (`LmEdgeRoute>>labelBounds`). Use a router following the bends (polyline or spline).

```
      [a]           [a]
       |             |
       |   ->   +---------+   the middle bend is as
       |        | uses    |   wide as the label
      [b]       +---------+
                     |
                    [b]
```
"
Class {
	#name : 'LmSugiyamaLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'layerGap',
		'nodeGap',
		'sweeps',
		'cycleRemover',
		'layerer',
		'crossingReducer',
		'coordinateAssigner',
		'orientation',
		'nodeOrder',
		'maximumLayerWidth',
		'edgeOrder',
		'groupBlock',
		'clusters',
		'edgeGap',
		'alignment',
		'loopSize',
		'compactsLayers',
		'concentrates',
		'modelOrder',
		'aspectRatio'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'private - demo' }
LmSugiyamaLayout class >> compilerPipelineGraph [
	"Answer a graph of compiler stages showing every kind of edge I handle: a cycle (debug back to compile), long edges (parse to compile, check to run), a loop (optimize on itself), two parallel edges (link to run), and a source far from the first layer (profile, used only by run). Nodes are 60 @ 20."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #parse #check #compile #optimize #link #run #debug #profile ) extent: [ :each | 60 @ 20 ].
	#( #( #parse #check ) #( #check #compile ) #( #parse #compile ) #( #compile #optimize ) #( #optimize #optimize )
	   #( #optimize #link ) #( #link #run ) #( #link #run ) #( #check #run ) #( #run #debug ) #( #debug #compile )
	   #( #profile #run ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	graph router: LmPolylineRouter new.
	^ graph
]

{ #category : 'phases' }
LmSugiyamaLayout class >> coordinateAssignmentChoices [
	"Answer the coordinate assignment phases the studio offers, by name."

	^ {
		  (#brandesKoepf -> LmBrandesKoepfCoordinateAssigner).
		  (#simple -> LmSimpleCoordinateAssigner) }
]

{ #category : 'phases' }
LmSugiyamaLayout class >> crossingReductionChoices [
	"Answer the crossing reduction phases the studio offers, by name."

	^ {
		  (#median -> LmMedianCrossingReducer).
		  (#barycenter -> LmBarycenterCrossingReducer) }
]

{ #category : 'phases' }
LmSugiyamaLayout class >> cycleRemovalChoices [
	"Answer the cycle removal phases the studio offers, by name."

	^ {
		  (#depthFirst -> LmDepthFirstCycleRemover).
		  (#greedy -> LmGreedyCycleRemover) }
]

{ #category : 'accessing' }
LmSugiyamaLayout class >> description [

	^ 'Draws directed edges in one direction, layer after layer, as dot does: cycles are broken, nodes are put in layers so that edges are short, layers are reordered to reduce crossings, then nodes get their coordinates. Long edges cross each layer straight, between its nodes, and never run over a node. Best for dependencies, pipelines, call graphs and other mostly acyclic directed graphs; the orientation chooses whether edges go down, up, right or left.'
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleClusters [
	"Inspect the layout of two nested boxes laid out as clusters: the nodes inside the boxes are in the layers below the node pointing to them."

	<example>
	^ LmGraph instanceNestedClusters computeLayout inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleCompactLayers [
	"Inspect a graph with a tall node laid out in compacted layers."

	<example>
	^ self sampleCompactLayers graph computeLayout inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleCompilerPipeline [
	"Inspect the layout of a compiler pipeline: the cycle through debug is broken but its edge still goes from debug to compile, the long edges cross each layer straight, entering and leaving it at a pair of waypoints, the loop on optimize and the two parallel edges from link to run are drawn by the router."

	<example>
	| graph |
	graph := self compilerPipelineGraph.
	graph layout: self instanceDefault.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleCoordinateAssigners [
	"Inspect the measures of the Bloc package dependencies laid out with each coordinate assigner: the default Brandes and Koepf one and the simple one."

	<example>
	^ ({
		   self instanceDefault.
		   self instanceSimpleCoordinates } collect: [ :each |
			   each coordinateAssigner class name -> (self samplePackages graph
				    layout: each;
				    computeLayout) metrics summary ]) asOrderedDictionary inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleCrossingReducers [
	"Inspect the measures of the Bloc package dependencies laid out with each crossing reducer: the default median one and the barycenter one."

	<example>
	^ ({
		   self instanceDefault.
		   self instanceBarycenter } collect: [ :each |
			   each crossingReducer class name -> (self samplePackages graph
				    layout: each;
				    computeLayout) metrics summary ]) asOrderedDictionary inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleCycleRemovers [
	"Inspect the measures of the Bloc package dependencies laid out with each cycle remover: the default depth-first one and the greedy one."

	<example>
	^ ({
		   self instanceDefault.
		   self instanceGreedyCycleRemoval } collect: [ :each |
			   each cycleRemover class name -> (self samplePackages graph
				    layout: each;
				    computeLayout) metrics summary ]) asOrderedDictionary inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleLayererMeasures [
	"Inspect the measures of the large sample laid out with the default network simplex layerer and with the short edges one."

	<example>
	^ ({
		   self instanceDefault.
		   self instanceShortEdgesLayering } collect: [ :each |
			   each layerer class name -> (self sampleLargeGraph graph
				    layout: each;
				    computeLayout) metrics summary ]) asOrderedDictionary inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleLayerers [
	"Inspect the layer of each stage of the pipeline with the default network simplex layerer and with the longest path one: only nodes whose edges get shorter move."

	<example>
	| graph short longest |
	graph := self compilerPipelineGraph.
	graph layout: self instanceDefault.
	short := graph computeLayout.
	graph layout: self instanceLongestPath.
	longest := graph computeLayout.
	^ (graph nodes collect: [ :each | each model -> ((short boundsOf: each) top @ (longest boundsOf: each) top) ]) inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleLeftRight [
	"Inspect the same pipeline laid out from left to right: layers are columns."

	<example>
	| graph |
	graph := self compilerPipelineGraph.
	graph layout: self instanceLeftRight.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmSugiyamaLayout class >> exampleWidthBounds [
	"Inspect what width a layered drawing of the package dependencies can keep: no less than the lower bound of its profile (460), down to the narrowest drawing reached (731, or 312 with concentrated edges), and the drawing kept within 1000 by maximumLayerWidth, next to its natural width (3091)."

	<example>
	| level plain |
	level := LmLevel childrenOf: self samplePackages graph.
	plain := self new.
	^ {
		  (#lowerBound -> ((LmGraphProfile on: level) minimumLayerWidthGap: 20 concentrating: false)).
		  (#narrowest -> (plain narrowestWidthOf: level)).
		  (#narrowestConcentrated -> ((self new
			     concentrates: true;
			     yourself) narrowestWidthOf: level)).
		  (#natural -> (plain place: level) bounds width).
		  (#keptWithin1000 -> ((self new
			     maximumLayerWidth: 1000;
			     yourself) place: level) bounds width) } inspect
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceBarycenter [
	"A layered layout reducing crossings with the barycenter heuristic, the default before the median one: faster, but more crossings on most graphs."

	<sampleInstance>
	^ self new
		  crossingReducer: LmBarycenterCrossingReducer new;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceClusters [
	"A layered layout taking the nested containers that use it as clusters: their nodes take part in its layers."

	<sampleInstance>
	^ self new
		  clusters: true;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceCompact [

	<sampleInstance>
	^ self new
		  layerGap: 25;
		  nodeGap: 10;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceCompactLayers [
	"A layered layout moving each node up toward the layer before, as far as the nodes above it allow."

	<sampleInstance>
	^ self new
		  compactsLayers: true;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceConcentrate [
	"A layered layout whose long edges with a common end share their bends."

	<sampleInstance>
	^ self new
		  concentrates: true;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceGreedyCycleRemoval [
	"A layered layout breaking cycles with the greedy heuristic of Eades, Lin and Smyth instead of a depth-first walk: fewer edges drawn against the flow."

	<sampleInstance>
	^ self new
		  cycleRemover: LmGreedyCycleRemover new;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceGroupedByPackage [
	"A layered layout for graphs of classes keeping straight the edges between two classes of one package (dot's group)."

	<sampleInstance>
	^ self new
		  groupBlock: [ :model | model isClass ifTrue: [ model package ] ];
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceLeftRight [
	"A layered layout whose layers are columns and whose edges point to the right, as dot's rankdir=LR."

	<sampleInstance>
	^ self new
		  orientation: #leftRight;
		  layerGap: 50;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceLongestPath [
	"A layered layout using the longest path layerer instead of the default network simplex one: every source is on the first layer."

	<sampleInstance>
	^ self new
		  layerer: LmLongestPathLayerer new;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceOutgoingEdgeOrder [
	"A layered layout keeping the edges leaving each node in the order they were added, as dot's ordering=out: children appear in the order the program gave them."

	<sampleInstance>
	^ self new
		  edgeOrder: #outgoing;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceShortEdgesLayering [
	"A layered layout choosing layers with the short edges heuristic, the default before network simplex: as fast, but longer edges, more crossings and more bends on most graphs."

	<sampleInstance>
	^ self new
		  layerer: LmShortEdgesLayerer new;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceSimpleCoordinates [
	"A layered layout placing vertices with the simple coordinate assigner, the default before Brandes and Koepf: more compact, but long edges zigzag."

	<sampleInstance>
	^ self new
		  coordinateAssigner: LmSimpleCoordinateAssigner new;
		  yourself
]

{ #category : 'instances' }
LmSugiyamaLayout class >> instanceVersion1Phases [
	"A layered layout with the phases of the first version: short edges layering, barycenter crossing reduction and simple coordinates (longer edges, more crossings and bends, long edges zigzag)."

	<sampleInstance>
	^ self new
		  layerer: LmShortEdgesLayerer new;
		  crossingReducer: LmBarycenterCrossingReducer new;
		  coordinateAssigner: LmSimpleCoordinateAssigner new;
		  yourself
]

{ #category : 'phases' }
LmSugiyamaLayout class >> layeringChoices [
	"Answer the layering phases the studio offers, by name; LmWidthBoundedLayerer is chosen through maximumLayerWidth instead."

	^ {
		  (#networkSimplex -> LmNetworkSimplexLayerer).
		  (#longestPath -> LmLongestPathLayerer).
		  (#shortEdges -> LmShortEdgesLayerer) }
]

{ #category : 'describing' }
LmSugiyamaLayout class >> layoutName [

	^ 'Layered (Sugiyama)'
]

{ #category : 'describing' }
LmSugiyamaLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #layerGap)
		label: 'Layer gap';
		default: 40;
		minimum: 0;
		help: 'Space between two layers.'.
	(aBuilder number: #nodeGap)
		label: 'Node gap';
		default: 20;
		minimum: 0;
		help: 'Smallest space between two nodes of a layer.'.
	(aBuilder number: #edgeGap)
		label: 'Edge gap';
		default: 20;
		minimum: 0;
		help:
			'Smallest space beside the bends of long edges in a layer (dot''s nodesep for edges, dagre''s edgesep): smaller than the node gap, long edges pack closer.'.
	(aBuilder number: #loopSize)
		label: 'Loop size';
		default: 20;
		minimum: 0;
		help:
			'Room kept beside a node for each of its loops, inside its layer (right of the node when layers are rows, below it when they are columns), so that loops do not cross a neighbor; 0 keeps none.'.
	(aBuilder number: #maximumLayerWidth)
		label: 'Maximum layer width';
		default: 0;
		minimum: 0;
		help:
			'Width the drawing may not exceed (its height when layers are columns), for wide and flat graphs; 0 for no limit. When set, it replaces the layering phase, wraps the components with rows of layers, and moves the nodes of each layer into the width once placed (long edges get bends). Limit: a node with many children cannot fit, as its edges pass through every layer below it; a layer wider than the limit makes the drawing as wide.'.
	(aBuilder number: #aspectRatio)
		label: 'Aspect ratio';
		default: 0.0;
		minimum: 0;
		help:
			'Width / height to come close to by wrapping a long and thin drawing: its layers are cut into chunks put side by side, edges crossing a cut going around the chunks (ELK''s graph wrapping); 0 does not wrap. Not with clusters, compacted layers or a maximum layer width.'.
	(aBuilder boolean: #clusters)
		label: 'Clusters';
		default: false;
		help:
			'Lay out the nested containers using this layout with clusters on as clusters of this one: their nodes take part in the layers, and an edge into a box places it. Containers under another layout stay boxes laid out alone. Experimental: drawings get wide when many edges cross clusters.'.
	(aBuilder boolean: #compactsLayers)
		label: 'Compact layers';
		default: false;
		help:
			'Move each node up toward the layer before, until it is the layer gap below the nodes above it, instead of below the tallest node of that layer: edges get shorter when node heights differ, and layers are no longer straight rows. Not with clusters.'.
	(aBuilder boolean: #concentrates)
		label: 'Concentrate';
		default: false;
		help:
			'Let long edges with a common end share their bends, as one trunk splitting near their other ends (dot''s concentrate): fewer bends side by side, narrower drawings. Not with clusters.'.
	(aBuilder number: #sweeps)
		label: 'Sweeps';
		default: 8;
		minimum: 0;
		help:
			'Number of down and up passes reordering the layers to reduce edge crossings; 0 keeps the order of the nodes in the graph.'.
	(aBuilder choice: #orientation)
		label: 'Orientation';
		choices: #( #topDown #bottomUp #leftRight #rightLeft );
		default: #topDown;
		help: 'Toward which side edges point: layers are rows for topDown and bottomUp, columns for leftRight and rightLeft.'.
	(aBuilder choice: #modelOrder)
		label: 'Node order';
		choices: #( #free #given #previous );
		default: #free;
		help:
			'Whether crossing reduction may reorder the nodes of a layer (ELK''s model order and interactive mode): given keeps the order of the graph in each layer, previous keeps the order of the drawing laid out before (new nodes are free); free lets it reorder them to cross less. Long edges stay free, so crossings are still reduced around the kept nodes; within a connected component only.'.
	(aBuilder choice: #edgeOrder)
		label: 'Edge order';
		choices: #( #free #outgoing #incoming );
		default: #free;
		help:
			'Whether crossing reduction may reorder the edges of a node: outgoing keeps the edges leaving each node in the order they were added, incoming those entering it (dot''s ordering=out and ordering=in); free lets it reorder them to cross less.'.
	self phaseParametersOn: aBuilder
]

{ #category : 'describing' }
LmSugiyamaLayout class >> phaseParametersOn: aBuilder [
	"Describe the choice of each phase, by name (see the class-side phases protocol)."

	(aBuilder choice: #cycleRemoval)
		label: 'Cycle removal';
		choices: (self cycleRemovalChoices collect: [ :each | each key ]);
		default: #depthFirst;
		help:
			'How cycles are broken: depthFirst reverses the edges going back in a depth-first walk; greedy (Eades, Lin and Smyth) reverses fewer of them.'.
	(aBuilder choice: #layering)
		label: 'Layering';
		choices: (self layeringChoices collect: [ :each | each key ]);
		default: #networkSimplex;
		help:
			'How nodes get their layers: networkSimplex (as dot) makes edges as short as possible; longestPath puts every source on the first layer; shortEdges is a fast heuristic. Ignored when the maximum layer width is set.'.
	(aBuilder choice: #crossingReduction)
		label: 'Crossing reduction';
		choices: (self crossingReductionChoices collect: [ :each | each key ]);
		default: #median;
		help:
			'How layers are reordered: median (as dot, with transpose) leaves fewer crossings; barycenter is two to four times faster.'.
	(aBuilder choice: #coordinateAssignment)
		label: 'Coordinates';
		choices: (self coordinateAssignmentChoices collect: [ :each | each key ]);
		default: #brandesKoepf;
		help:
			'How nodes get their positions in a layer: brandesKoepf keeps long edges straight; simple is more compact, but long edges zigzag.'.
	(aBuilder choice: #alignment)
		label: 'Alignment';
		choices: #( #balanced #upLeft #upRight #downLeft #downRight );
		default: #balanced;
		help:
			'Which Brandes-Koepf placement is used (dagre''s align): balanced takes the middle of the four; each other one aligns nodes with their upper or lower neighbors, packed to the left or right. Only for brandesKoepf coordinates.'
]

{ #category : 'samples' }
LmSugiyamaLayout class >> pipelineEdges [
	"Answer the edges of a pipeline of 16 stages, s1 to s16, where every third stage also feeds a check that joins the pipeline two stages later."

	^ Array streamContents: [ :stream |
		  1 to: 15 do: [ :index |
			  stream nextPut: {
				  ('s' , index printString) asSymbol.
				  ('s' , (index + 1) printString) asSymbol }.
			  (index \\ 3 = 1 and: [ index + 2 <= 16 ]) ifTrue: [
				  | check |
				  check := ('check' , index printString) asSymbol.
				  stream
					  nextPut: {
						  ('s' , index printString) asSymbol.
						  check };
					  nextPut: {
						  check.
						  ('s' , (index + 2) printString) asSymbol } ] ] ]
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleClassesLeftRight [

	<layoutSample>
	^ self newSample
		  name: 'Large tree, left to right';
		  description: 'Sixty classes of the Collection hierarchy in layers as columns.';
		  edges: self largeHierarchyEdges;
		  parameters: {
			  (#orientation -> #leftRight).
			  (#nodeGap -> 6) };
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleCompactLayers [

	<layoutSample>
	^ self sampleLongEdge
		  name: 'Tall node, layers compacted';
		  description: 'The same graph with compacted layers: each node moves up until it is the layer gap below the nodes above it.';
		  parameters: { (#compactsLayers -> true) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleLargeGraph [

	<layoutSample>
	^ self largeSample
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleLongEdge [

	<layoutSample>
	^ self newSample
		  name: 'Tall node, layers not compacted';
		  description:
			  'A tall node pushes its whole layer down: the layer below starts under it, leaving empty room under the short nodes.';
		  edges: self tallNodeEdges;
		  extents: #( #( #b 30 120 ) );
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleLongPipeline [

	<layoutSample>
	^ self newSample
		  name: 'Long pipeline';
		  description: 'Sixteen stages in a row with side checks: a long and thin drawing, one layer per stage.';
		  edges: self pipelineEdges;
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleLongPipelineWrapped [

	<layoutSample>
	^ self sampleLongPipeline
		  name: 'Long pipeline, wrapped';
		  description:
			  'The same pipeline cut into chunks of layers put side by side, close to a 4:3 drawing; edges crossing a cut go around the chunks.';
		  parameters: { (#aspectRatio -> 1.33) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleMonticello [

	<layoutSample>
	^ self monticelloSample
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleNestedBoxes [
	<layoutSample>
	^ self nestedSample
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleNotATree [

	<layoutSample>
	^ self notATreeSample
		  description: 'Two roots, a node with two parents, a cycle and a loop: the cycle is broken by reversing an edge.';
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> samplePackages [

	<layoutSample>
	^ self packagesSample
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> samplePackagesConcentrated [

	<layoutSample>
	^ self samplePackages
		  name: 'Packages, concentrated edges';
		  description:
			  'The package dependencies with concentrated edges: long edges leaving or entering the same package share one trunk, so the drawing is narrower.';
		  parameters: { (#concentrates -> true) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> samplePackagesOrthogonal [

	<layoutSample>
	^ self samplePackages
		  name: 'Packages, orthogonal edges';
		  description:
			  'The package dependencies with orthogonal edges: each turns halfway between two layers, and a long edge turns again between the layers it crosses.';
		  graphParameters: { (#router -> LmTaxiRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleStateMachine [

	<layoutSample>
	^ self newSample
		  name: 'State machine';
		  description:
			  'The states of a network connection: cycles back to earlier states, loops, and two transitions between the same states.';
		  edges:
			  #( #( #idle #connecting ) #( #connecting #connected ) #( #connecting #failed ) #( #connected #sending )
			     #( #sending #connected ) #( #sending #sending ) #( #connected #closing ) #( #closing #idle ) #( #failed #idle )
			     #( #failed #connecting ) #( #failed #connecting ) #( #connected #failed ) );
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleStateMachineLeftRight [

	<layoutSample>
	^ self sampleStateMachine
		  name: 'State machine, left to right';
		  description:
			  'The states of a network connection with layers as columns: the loop of sending goes below its state, inside its column, where room is kept for it.';
		  parameters: { (#orientation -> #leftRight) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> sampleWideTree [

	<layoutSample>
	^ self newSample
		  name: 'Large tree, layers wrapped';
		  description:
			  'Sixty classes of the Collection hierarchy, a wide and flat graph: a maximum layer width splits the widest layers.';
		  edges: self largeHierarchyEdges;
		  parameters: { (#maximumLayerWidth -> 1500) };
		  graphParameters: { (#router -> LmPolylineRouter new) };
		  yourself
]

{ #category : 'samples' }
LmSugiyamaLayout class >> tallNodeEdges [
	"Answer the edges of a graph whose node #b, given a tall extent, shows what compaction between layers does."

	^ #( #( #a #c ) #( #b #d ) #( #c #e ) #( #d #e ) #( #a #e ) #( #a #f ) #( #f #g ) )
]

{ #category : 'accessing' }
LmSugiyamaLayout >> alignment [

	^ alignment ifNil: [ #balanced ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> alignment: aSymbol [
	"Have the Brandes-Koepf coordinates use one alignment (#upLeft, #upRight, #downLeft, #downRight, as dagre's align) instead of balancing the four (#balanced)."

	alignment := aSymbol
]

{ #category : 'accessing' }
LmSugiyamaLayout >> aspectRatio [

	^ aspectRatio ifNil: [ 0.0 ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> aspectRatio: aNumber [
	"Width / height to come close to by wrapping a long and thin drawing: its layers are cut into chunks put side by side (LmLayerWrapping, ELK's graph wrapping); 0 (the default) does not wrap. Not with clusters, compacted layers or a maximum layer width."

	aspectRatio := aNumber
]

{ #category : 'private' }
LmSugiyamaLayout >> bandBorderOf: aNode at: aPoint in: aLevel bands: aDictionaryOfBands sign: anInteger [
	"Answer the top-down point where an edge leaving aNode, centered at aPoint, toward the layers on the side anInteger says (1 below, -1 above), reaches the border of the band of its layer; nil when aNode is about as thick as the band, so its own border is enough."

	| extent half band |
	extent := aLevel extentOf: aNode.
	half := (self isVertical
		         ifTrue: [ extent y ]
		         ifFalse: [ extent x ]) / 2.
	band := aDictionaryOfBands at: (aPoint y roundTo: 0.01) ifAbsent: [ ^ nil ].
	band - half > 1 ifFalse: [ ^ nil ].
	^ aPoint x @ (aPoint y + (band * anInteger))
]

{ #category : 'private' }
LmSugiyamaLayout >> bendsOf: anEdge in: aLayering mapping: aMapping [
	"Answer the dummy vertices anEdge goes through, from its source to its target."

	| connection chain bends |
	connection := aMapping at: anEdge source -> anEdge target ifAbsent: [ aMapping at: anEdge target -> anEdge source ].
	chain := aLayering chainOf: connection.
	bends := chain copyFrom: 2 to: chain size - 1.
	^ connection key == anEdge source
		  ifTrue: [ bends ]
		  ifFalse: [ bends reversed ]
]

{ #category : 'private' }
LmSugiyamaLayout >> bendsOf: anEdge through: somePoints in: aLevel centers: aDictionary bands: aDictionaryOfBands [
	"Answer the top-down bends of anEdge going through somePoints, the centers of its dummy vertices from its source to its target: each one becomes the two ends of a segment across its layer, where the edge enters and leaves the band of the nodes of that layer; a point in a layer without a band stays alone. An end thinner than the band of its layer gets a bend on the border of that band, straight across from its center, so the edge does not run aslant over its thicker neighbors. With compacted layers, a layer may tuck under the thin nodes of the one before, so a band is not free: the points stay as they are."

	| source target sign bends |
	source := aDictionary at: anEdge source.
	target := aDictionary at: anEdge target.
	(compactsLayers == true or: [ (source y roundTo: 0.01) = (target y roundTo: 0.01) ]) ifTrue: [ ^ somePoints ].
	sign := target y > source y
		        ifTrue: [ 1 ]
		        ifFalse: [ -1 ].
	bends := OrderedCollection new.
	(self
		 bandBorderOf: anEdge source
		 at: source
		 in: aLevel
		 bands: aDictionaryOfBands
		 sign: sign) ifNotNil: [ :point | bends add: point ].
	somePoints do: [ :each |
		| half |
		half := aDictionaryOfBands at: (each y roundTo: 0.01) ifAbsent: [ 0 ].
		half > 0
			ifTrue: [
				bends
					add: each x @ (each y - (half * sign));
					add: each x @ (each y + (half * sign)) ]
			ifFalse: [ bends add: each ] ].
	(self
		 bandBorderOf: anEdge target
		 at: target
		 in: aLevel
		 bands: aDictionaryOfBands
		 sign: sign negated) ifNotNil: [ :point | bends add: point ].
	^ bends asArray
]

{ #category : 'accessing' }
LmSugiyamaLayout >> childrenSortBlock: aBlock [
	"Sort the nodes with aBlock, which answers whether its first model goes before its second one, before laying them out: the nodes of each layer start in that order, and keep it where crossing reduction finds no better one. Without it, they start in the order of the graph."

	nodeOrder := [ :nodes | nodes asArray sort: [ :p :q | aBlock value: p model value: q model ] ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> clusters [

	^ clusters
]

{ #category : 'accessing' }
LmSugiyamaLayout >> clusters: aBoolean [

	clusters := aBoolean
]

{ #category : 'private' }
LmSugiyamaLayout >> compactLayersOf: aLayering centers: aDictionary [
	"Move the vertices in aDictionary (vertex -> center) up toward the layer before when I compact layers: see LmLayerCompaction."

	compactsLayers ifTrue: [ (LmLayerCompaction layering: aLayering centers: aDictionary layerGap: layerGap gap: nodeGap) run ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> compactsLayers [

	^ compactsLayers
]

{ #category : 'accessing' }
LmSugiyamaLayout >> compactsLayers: aBoolean [

	compactsLayers := aBoolean
]

{ #category : 'accessing' }
LmSugiyamaLayout >> concentrates [

	^ concentrates
]

{ #category : 'accessing' }
LmSugiyamaLayout >> concentrates: aBoolean [
	"Set whether long edges with a common end share their bends, as one trunk splitting near their other ends (dot's concentrate). Not with clusters."

	concentrates := aBoolean
]

{ #category : 'private' }
LmSugiyamaLayout >> connectionsOf: aCollectionOfEdges mapping: aMapping [
	"Answer the connections laid out for aCollectionOfEdges, loops left out, in the order of the edges, each once."

	^ ((aCollectionOfEdges reject: [ :each | each isLoop ]) collect: [ :each |
		   aMapping at: each source -> each target ifAbsent: [ aMapping at: each target -> each source ] ] as: OrderedCollection) removeDuplicates
]

{ #category : 'private' }
LmSugiyamaLayout >> constrain: aLayering level: aLevel mapping: aMapping [
	"Give aLayering the constraints of my model order, my edge order and my groups, before crossing reduction."

	self keepModelOrderIn: aLayering level: aLevel.
	self keepEdgeOrderIn: aLayering edges: aLevel edges mapping: aMapping.
	self groupEdgesIn: aLayering connections: (self connectionsOf: aLevel edges mapping: aMapping)
]

{ #category : 'accessing' }
LmSugiyamaLayout >> coordinateAssigner [

	^ coordinateAssigner
]

{ #category : 'accessing' }
LmSugiyamaLayout >> coordinateAssigner: aPhase [
	"aPhase answers centersOf: aLayering nodeGap: aNumber layerGap: aNumber."

	coordinateAssigner := aPhase
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> coordinateAssignment [
	"Answer the name of my coordinate assignment phase (see coordinateAssignmentChoices), nil for another phase."

	^ self nameOf: coordinateAssigner among: self class coordinateAssignmentChoices
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> coordinateAssignment: aSymbol [

	coordinateAssigner := self phaseNamed: aSymbol among: self class coordinateAssignmentChoices
]

{ #category : 'accessing' }
LmSugiyamaLayout >> crossingReducer [

	^ crossingReducer
]

{ #category : 'accessing' }
LmSugiyamaLayout >> crossingReducer: aPhase [
	"aPhase understands reduce: aLayering sweeps: anInteger."

	crossingReducer := aPhase
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> crossingReduction [
	"Answer the name of my crossing reduction phase (see crossingReductionChoices), nil for another phase."

	^ self nameOf: crossingReducer among: self class crossingReductionChoices
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> crossingReduction: aSymbol [

	crossingReducer := self phaseNamed: aSymbol among: self class crossingReductionChoices
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> cycleRemoval [
	"Answer the name of my cycle removal phase (see cycleRemovalChoices), nil for another phase."

	^ self nameOf: cycleRemover among: self class cycleRemovalChoices
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> cycleRemoval: aSymbol [

	cycleRemover := self phaseNamed: aSymbol among: self class cycleRemovalChoices
]

{ #category : 'accessing' }
LmSugiyamaLayout >> cycleRemover [

	^ cycleRemover
]

{ #category : 'accessing' }
LmSugiyamaLayout >> cycleRemover: aPhase [
	"aPhase answers acyclicConnectionsOf: aLevel."

	cycleRemover := aPhase
]

{ #category : 'accessing' }
LmSugiyamaLayout >> edgeGap [
	"Answer the smallest space beside the bends of long edges in a layer: the node gap unless set."

	^ edgeGap ifNil: [ nodeGap ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> edgeGap: aNumber [

	edgeGap := aNumber
]

{ #category : 'accessing' }
LmSugiyamaLayout >> edgeOrder [

	^ edgeOrder
]

{ #category : 'accessing' }
LmSugiyamaLayout >> edgeOrder: aSymbol [

	edgeOrder := aSymbol
]

{ #category : 'private' }
LmSugiyamaLayout >> effectiveLayerer [
	"Answer the layerer to use: one keeping layers within maximumLayerWidth when it is positive, my layerer otherwise."

	^ maximumLayerWidth > 0
		  ifTrue: [ LmWidthBoundedLayerer maximumWidth: maximumLayerWidth nodeGap: nodeGap ]
		  ifFalse: [ layerer ]
]

{ #category : 'private' }
LmSugiyamaLayout >> fitLayersOf: aLayering centers: aDictionary [
	"Move the vertices in aDictionary (vertex -> center) into maximumLayerWidth when it is positive and the drawing is wider: see LmLayerFitting."

	maximumLayerWidth > 0 ifTrue: [
		(LmLayerFitting
			 layering: aLayering
			 centers: aDictionary
			 width: maximumLayerWidth
			 nodeGap: nodeGap) run ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> groupBlock: aBlock [
	"Put the nodes in groups with aBlock, which answers the group of a model, nil for none: an edge whose ends are in one group weighs a hundred times more in crossing reduction and is kept straight (dot's group)."

	groupBlock := aBlock
]

{ #category : 'private' }
LmSugiyamaLayout >> groupEdgesIn: aLayering connections: aCollectionOfConnections [
	"Group, in aLayering, each connection whose ends are in one group."

	aCollectionOfConnections do: [ :each |
		| group |
		group := groupBlock value: each key model.
		(group isNotNil and: [ group = (groupBlock value: each value model) ]) ifTrue: [ aLayering group: each ] ]
]

{ #category : 'initialization' }
LmSugiyamaLayout >> initialize [

	super initialize.
	layerGap := 40.
	nodeGap := 20.
	sweeps := 8.
	orientation := #topDown.
	edgeOrder := #free.
	maximumLayerWidth := 0.
	clusters := false.
	compactsLayers := false.
	concentrates := false.
	cycleRemover := LmDepthFirstCycleRemover new.
	layerer := LmNetworkSimplexLayerer new.
	crossingReducer := LmMedianCrossingReducer new.
	coordinateAssigner := LmBrandesKoepfCoordinateAssigner new.
	nodeOrder := [ :nodes | nodes ].
	groupBlock := [ :model | nil ]
]

{ #category : 'private' }
LmSugiyamaLayout >> isVertical [
	"Answer whether layers are rows (edges go down or up)."

	^ #( #topDown #bottomUp ) includes: orientation
]

{ #category : 'private' }
LmSugiyamaLayout >> keepEdgeOrderIn: aLayering edges: aCollectionOfEdges mapping: aMapping [
	"Unless my edge order is free, keep in order, in aLayering, the first vertex of the edges leaving each node (#outgoing), or the last one before each node of the edges entering it (#incoming), in the order of aCollectionOfEdges, the edges of the level; aMapping answers the connection laid out for each edge, cycles broken."

	| groups |
	edgeOrder = #free ifTrue: [ ^ self ].
	groups := OrderedDictionary new.
	(self connectionsOf: aCollectionOfEdges mapping: aMapping) do: [ :each |
		| chain |
		chain := aLayering chainOf: each.
		edgeOrder = #outgoing
			ifTrue: [ (groups at: each key ifAbsentPut: [ OrderedCollection new ]) add: (chain at: 2) ]
			ifFalse: [ (groups at: each value ifAbsentPut: [ OrderedCollection new ]) add: (chain at: chain size - 1) ] ].
	groups do: [ :each | aLayering keepInOrder: each asArray ]
]

{ #category : 'private' }
LmSugiyamaLayout >> keepLabelRoomIn: aLayering level: aLevel mapping: aMapping [
	"Give the middle bend of each labelled edge the extent of its label, so that crossing reduction and coordinates keep room for it where the route puts it (LmEdgeRoute>>labelCenter); with an even number of bends, both middle bends take it. As dot does, the layering made a labelled edge span two layers at least."

	aLevel edges do: [ :edge |
		(edge hasLabel and: [ edge isLoop not ]) ifTrue: [
			| bends extent middle |
			bends := self bendsOf: edge in: aLayering mapping: aMapping.
			bends ifNotEmpty: [
				extent := self isVertical
					          ifTrue: [ edge labelExtent ]
					          ifFalse: [ edge labelExtent transposed ].
				middle := bends size + 1 // 2.
				aLayering extentOf: (bends at: middle) put: extent.
				bends size even ifTrue: [ aLayering extentOf: (bends at: middle + 1) put: extent ] ] ] ]
]

{ #category : 'private' }
LmSugiyamaLayout >> keepLoopRoomIn: aLayering level: aLevel [
	"Keep room beside each node with loops, loopSize per loop, along its layer: the router draws loops inside the layer, on the right of their node when layers are rows, below it when they are columns (see LmRouter>>loopPointsOf:rank:in:; dagre makes room for self-loops the same way). The layering is transposed when layers are columns, so the room is along its rows in both cases."

	self loopSize > 0 ifFalse: [ ^ self ].
	(aLevel edges select: [ :each | each isLoop ] thenCollect: [ :each | each source ]) asBag doWithOccurrences: [ :node :count |
		aLayering loopRoom: self loopSize * count of: node ]
]

{ #category : 'private' }
LmSugiyamaLayout >> keepModelOrderIn: aLayering level: aLevel [
	"Unless my model order is free, keep in order, in each layer of aLayering and within each cluster, the nodes ranked by modelRanksOf: (the others, dummies included, stay free)."

	| ranks |
	ranks := self modelRanksOf: aLevel.
	ranks ifEmpty: [ ^ self ].
	aLayering layers copy do: [ :layer |
		((layer select: [ :each | ranks includesKey: each ]) groupedBy: [ :each | aLayering clusterOf: each ]) do: [ :group |
			aLayering keepInOrder: (group asArray sort: [ :a :b | (ranks at: a) <= (ranks at: b) ]) ] ]
]

{ #category : 'testing' }
LmSugiyamaLayout >> layerAxis [

	^ self isVertical
		  ifTrue: [ 0 @ 1 ]
		  ifFalse: [ 1 @ 0 ]
]

{ #category : 'private' }
LmSugiyamaLayout >> layerBandsOf: aLevel centers: aDictionary [
	"Answer, for the top-down position across the layers of each layer center, half the thickness of the band its nodes take across the layers."

	| bands |
	bands := Dictionary new.
	aLevel nodes do: [ :each |
		| extent half key |
		extent := aLevel extentOf: each.
		half := (self isVertical
			         ifTrue: [ extent y ]
			         ifFalse: [ extent x ]) / 2.
		key := (aDictionary at: each) y roundTo: 0.01.
		bands at: key put: ((bands at: key ifAbsent: [ 0 ]) max: half) ].
	^ bands
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerGap [

	^ layerGap
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerGap: aNumber [

	layerGap := aNumber
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerer [

	^ layerer
]

{ #category : 'accessing' }
LmSugiyamaLayout >> layerer: aPhase [
	"aPhase answers layersOf: aLevel connections: acyclicConnections."

	layerer := aPhase
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> layering [
	"Answer the name of my layering phase (see layeringChoices), nil for another phase."

	^ self nameOf: layerer among: self class layeringChoices
]

{ #category : 'accessing - phases by name' }
LmSugiyamaLayout >> layering: aSymbol [

	layerer := self phaseNamed: aSymbol among: self class layeringChoices
]

{ #category : 'accessing' }
LmSugiyamaLayout >> loopSize [
	"Answer the room kept beside a node for each of its loops, as wide as the loops the router draws."

	^ loopSize ifNil: [ 20 ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> loopSize: aNumber [

	loopSize := aNumber
]

{ #category : 'accessing' }
LmSugiyamaLayout >> maximumLayerWidth [
	"Answer the width a layer may not exceed (its height when layers are columns), or 0 for no limit."

	^ maximumLayerWidth
]

{ #category : 'accessing' }
LmSugiyamaLayout >> maximumLayerWidth: aNumber [

	maximumLayerWidth := aNumber
]

{ #category : 'accessing' }
LmSugiyamaLayout >> modelOrder [

	^ modelOrder ifNil: [ #free ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> modelOrder: aSymbol [
	"How strongly the nodes of a layer keep an order through crossing reduction (ELK's model order and interactive mode): #free (the default) lets crossing reduction order them; #given keeps the order of the graph (after childrenSortBlock:, if any); #previous, when laid out from a previous result (LmGraph>>computeLayoutFrom:), keeps the order the nodes of that result had, new nodes being free. Dummy vertices of long edges stay free, so crossings are still reduced around the kept nodes."

	modelOrder := aSymbol
]

{ #category : 'private' }
LmSugiyamaLayout >> modelRanksOf: aLevel [
	"Answer, for each node of aLevel whose order my model order keeps, a key to sort it by: its place in the graph order (#given), or its previous coordinate along the layers when aLevel comes from a previous result (#previous); empty when nothing is kept."

	| ranks |
	ranks := IdentityDictionary new.
	self modelOrder = #given ifTrue: [ (nodeOrder value: aLevel nodes) doWithIndex: [ :each :index | ranks at: each put: index ] ].
	(self modelOrder = #previous and: [ aLevel hasPrevious ]) ifTrue: [
		(self previousKeysOf: aLevel) keysAndValuesDo: [ :node :key |
			(aLevel previousCenterOf: node) ifNotNil: [ ranks at: node put: key ] ] ].
	^ ranks
]

{ #category : 'private' }
LmSugiyamaLayout >> nameOf: aPhase among: aCollectionOfAssociations [
	"Answer the name of aPhase among aCollectionOfAssociations (name -> phase class), nil for a phase that is not among them."

	^ (aCollectionOfAssociations detect: [ :each | aPhase class == each value ] ifNone: [ ^ nil ]) key
]

{ #category : 'measuring' }
LmSugiyamaLayout >> narrowestWidthOf: aLevel [
	"Answer the width of the narrowest drawing I reach for aLevel, as asked for with an impossible maximum layer width (1): a width goal below it is out of my reach. It is the height when layers are columns. It lays aLevel out once, with my other settings."

	| bounds |
	bounds := (self copy
		           maximumLayerWidth: 1;
		           place: aLevel) bounds.
	^ self isVertical
		  ifTrue: [ bounds width ]
		  ifFalse: [ bounds height ]
]

{ #category : 'accessing' }
LmSugiyamaLayout >> nodeGap [

	^ nodeGap
]

{ #category : 'accessing' }
LmSugiyamaLayout >> nodeGap: aNumber [

	nodeGap := aNumber
]

{ #category : 'private' }
LmSugiyamaLayout >> orderLayersOf: aLayering likePreviousOf: aLevel [
	"When aLevel has previous centers, order the nodes of each layer of aLayering by their previous coordinate along the layer (previousKeysOf:), so that crossing reduction starts from the previous drawing; dummies and merged vertices keep their places (giving dummies the coordinate between the ends of their chain was tried and made drawings less stable). Layers themselves are left as the layerer made them."

	| keys |
	aLevel hasPrevious ifFalse: [ ^ self ].
	keys := self previousKeysOf: aLevel.
	aLayering layers doWithIndex: [ :layer :index |
		| slots nodes arranged |
		slots := (1 to: layer size) select: [ :i | keys includesKey: (layer at: i) ].
		nodes := slots collect: [ :i | layer at: i ] as: Array.
		nodes := (nodes withIndexCollect: [ :each :rank |
			          {
				          (keys at: each).
				          rank.
				          each } ])
			         sort: [ :a :b | a first < b first or: [ a first = b first and: [ a second <= b second ] ] ];
			         collect: [ :each | each third ].
		arranged := layer asArray copy.
		slots with: nodes do: [ :slot :node | arranged at: slot put: node ].
		aLayering layerAt: index put: arranged ]
]

{ #category : 'private' }
LmSugiyamaLayout >> orient: aPoint [
	"Answer where aPoint, computed for a top-down layout, goes in my orientation."

	orientation = #bottomUp ifTrue: [ ^ aPoint x @ aPoint y negated ].
	orientation = #leftRight ifTrue: [ ^ aPoint y @ aPoint x ].
	orientation = #rightLeft ifTrue: [ ^ aPoint y negated @ aPoint x ].
	^ aPoint
]

{ #category : 'accessing' }
LmSugiyamaLayout >> orientation [

	^ orientation
]

{ #category : 'accessing' }
LmSugiyamaLayout >> orientation: aSymbol [

	orientation := aSymbol
]

{ #category : 'private' }
LmSugiyamaLayout >> phaseNamed: aSymbol among: aCollectionOfAssociations [
	"Answer a new phase of the class named aSymbol among aCollectionOfAssociations (name -> phase class)."

	^ (aCollectionOfAssociations detect: [ :each | each key = aSymbol ]) value new
]

{ #category : 'placing' }
LmSugiyamaLayout >> place: aLevel [
	"Each connected component is laid out alone, then they are put side by side, in rows no wider than maximumLayerWidth when it bounds the width of rows of layers."

	^ (LmComponentPacker new
		   maximumWidth: (self isVertical ifTrue: [ maximumLayerWidth ] ifFalse: [ 0 ]);
		   yourself)
		  place: aLevel
		  componentsWith: [ :each | self placeComponent: each ]
]

{ #category : 'placing' }
LmSugiyamaLayout >> placeClustered: aClusteredLevel [
	"Lay out the members of aClusteredLevel as one component, so that a cluster is never split between components, with my layering told the clusters."

	^ LmClusteredPlacement
		  placement: (self placeComponent: aClusteredLevel level clusters: aClusteredLevel)
		  clusters: aClusteredLevel
]

{ #category : 'private' }
LmSugiyamaLayout >> placeComponent: aLevel [

	^ self placeComponent: aLevel clusters: nil
]

{ #category : 'private' }
LmSugiyamaLayout >> placeComponent: aLevel clusters: aClusteredLevel [
	"Lay out aLevel top-down, its nodes in the order of the sort block, on a transposed level when layers are columns, then orient the centers and bends. aClusteredLevel, when not nil, gives the clusters holding the nodes of aLevel: their vertices stay together in each layer, sibling clusters take one order in all layers, and clusters are moved apart once the coordinates are known."

	| sorted oriented mapping acyclic layering centers |
	sorted := aLevel reorderedAs: (nodeOrder value: aLevel nodes).
	oriented := self isVertical
		            ifTrue: [ sorted ]
		            ifFalse: [ sorted transposed ].
	mapping := cycleRemover acyclicConnectionsOf: oriented.
	acyclic := (oriented connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	layering := LmLayering
		            level: oriented
		            layers: (self effectiveLayerer layersOf: oriented connections: acyclic)
		            connections: acyclic.
	layering edgeGap: self edgeGap.
	(concentrates and: [ aClusteredLevel isNil ]) ifTrue: [ layering concentrate ].
	self keepLoopRoomIn: layering level: aLevel.
	self keepLabelRoomIn: layering level: aLevel mapping: mapping.
	aClusteredLevel ifNotNil: [ layering clusters: aClusteredLevel ].
	self constrain: layering level: aLevel mapping: mapping.
	self orderLayersOf: layering likePreviousOf: aLevel.
	crossingReducer reduce: layering sweeps: sweeps.
	layering settleClusterOrder.
	coordinateAssigner alignment: self alignment.
	centers := coordinateAssigner centersOf: layering nodeGap: nodeGap layerGap: layerGap.
	layering separateClustersIn: centers gap: nodeGap.
	aClusteredLevel ifNil: [
		self fitLayersOf: layering centers: centers.
		self compactLayersOf: layering centers: centers ].
	^ self
		  placementOf: aLevel
		  centers: centers
		  layering: layering
		  mapping: mapping
]

{ #category : 'private' }
LmSugiyamaLayout >> placementOf: aLevel centers: aDictionary layering: aLayering mapping: aMapping [
	"Answer the placement of aLevel from the centers of the vertices of aLayering, oriented: its nodes, and the bends of its edges (aMapping answers the connection laid out for each edge). An edge crosses each layer it passes through straight, across the layer, along the band its nodes take (see bendsOf:through:in:centers:bands:), as dot does: it only runs aslant in the gaps between layers, never over the nodes of a layer. When I wrap the drawing (aspectRatio), nodes and bends move with their chunk and an edge crossing a cut gets a detour around the chunks (LmLayerWrapping)."

	| placement bands wrapping |
	placement := LmPlacement on: aLevel.
	wrapping := self wrappingOf: aLayering centers: aDictionary.
	aLevel nodes do: [ :each |
		| center |
		center := aDictionary at: each.
		wrapping ifNotNil: [ center := wrapping transform: center ].
		placement centerAt: each put: (self orient: center) ].
	bands := self layerBandsOf: aLevel centers: aDictionary.
	aLevel edges do: [ :each |
		each isLoop ifFalse: [
			| points |
			points := self
				          bendsOf: each
				          through: ((self bendsOf: each in: aLayering mapping: aMapping) collect: [ :vertex | aDictionary at: vertex ])
				          in: aLevel
				          centers: aDictionary
				          bands: bands.
			wrapping ifNotNil: [
				points := (wrapping transformRoute: { (aDictionary at: each source) } , points , { (aDictionary at: each target) })
					          allButFirst allButLast ].
			points := points collect: [ :point | self orient: point ].
			points ifNotEmpty: [ placement waypointsAt: each put: points ] ] ].
	^ placement
]

{ #category : 'private' }
LmSugiyamaLayout >> previousKeysOf: aLevel [
	"Answer, for each node of aLevel, its previous coordinate along the layers (x when layers are rows); a new node takes the mean coordinate of its kept neighbors, or infinity when it has none."

	| keys along |
	along := self isVertical
		         ifTrue: [ [ :point | point x ] ]
		         ifFalse: [ [ :point | point y ] ].
	keys := IdentityDictionary new.
	aLevel nodes do: [ :each | (aLevel previousCenterOf: each) ifNotNil: [ :center | keys at: each put: (along value: center) ] ].
	aLevel nodes do: [ :each |
		(keys includesKey: each) ifFalse: [
			| kept |
			kept := (aLevel neighborsOf: each) select: [ :neighbor | (aLevel previousCenterOf: neighbor) isNotNil ].
			keys at: each put: (kept
				 ifEmpty: [ Float infinity ]
				 ifNotEmpty: [
				 (kept inject: 0 into: [ :sum :neighbor | sum + (along value: (aLevel previousCenterOf: neighbor)) ]) / kept size ]) ] ].
	^ keys
]

{ #category : 'accessing' }
LmSugiyamaLayout >> sweeps [

	^ sweeps
]

{ #category : 'accessing' }
LmSugiyamaLayout >> sweeps: anInteger [

	sweeps := anInteger
]

{ #category : 'testing' }
LmSugiyamaLayout >> takesPartInClusters [
	"I lay out the nested containers using me as clusters of the container above them."

	^ clusters
]

{ #category : 'private' }
LmSugiyamaLayout >> wrappingOf: aLayering centers: aDictionary [
	"Answer the wrapping of the drawing of aLayering (LmLayerWrapping, run), or nil when I do not wrap. The wrapping works in the top-down frame, where width and height are swapped when layers are columns, so it aims at the inverse ratio then."

	| ratio |
	(self aspectRatio > 0 and: [ clusters ~~ true and: [ compactsLayers ~~ true and: [ maximumLayerWidth <= 0 ] ] ]) ifFalse: [
		^ nil ].
	ratio := self isVertical
		         ifTrue: [ self aspectRatio ]
		         ifFalse: [ 1 / self aspectRatio ].
	^ (LmLayerWrapping
		   layering: aLayering
		   centers: aDictionary
		   aspectRatio: ratio
		   gap: layerGap)
		  run;
		  yourself
]
