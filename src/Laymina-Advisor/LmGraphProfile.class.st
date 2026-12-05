"
I am the profile of a level to lay out: the facts about its graph that tell which layouts fit it, measured once and shared by whoever asks. Size, edges and components; degrees, the largest fan-out and the share of leaves; whether it is a forest, a ring or has a hub; the share of edges going back; the depth and the widest layer of a longest-path layering; the extents of the nodes.

## Examples

```
LmGraphProfile instanceCollectionHierarchy
```

## Design Rationale

- **Facts, not decisions.** I say what a graph is like; layout selectors (see the plan of the layout advisor) decide what fits it. Knowledge such as ""a width limit on a layered layout fails when a node has many children"" reads my facts (`largestFanOut`) instead of walking the graph again.
- **The definitions of `LmAutomaticLayout`.** Degrees count distinct neighbors with edges taken both ways; a forest has one edge less than nodes per component; a hub is joined to nine tenths of the other nodes at least; back edges are those `LmDepthFirstCycleRemover` reverses. Its rules can therefore read me without changing a choice.
- **Layers as a layered layout sees them.** `depth` and `widestLayerSize` come from `LmLongestPathLayerer` on the connections with cycles broken: they tell how tall and how crowded a layered drawing would be at least. `sharedLongEdgeCount` counts on the same layers the long edges sharing an end, those a layered layout can concentrate.
- **A lower bound of the width** (`minimumLayerWidthGap:concentrating:`): no layered drawing is narrower than its widest node, nor, without concentrated edges, than the k - 1 gaps the k neighbors (or bends) of the busiest node take in the next layer. It costs one walk and needs no layout; `LmSugiyamaLayout>>narrowestWidthOf:` gives the matching upper bound by laying out once. See `LmGraphProfile exampleMinimumLayerWidth`.

## Usage

1. Code that chooses a layout creates me with `on:` for one level, then asks me its facts.
2. I am computed once, at creation, for the walks (degrees, components, cycles and layers); cheap facts are computed when asked. I do not change afterwards and do not follow later changes of the level.

## Implementation Notes

Creation costs a few linear passes plus a depth-first walk and a topological sort: about the cost of a cheap layout.

## Invariants and Assumptions

- Ratios (`leafRatio`, `backEdgeRatio`) are between 0 and 1, and 0 for an empty level or a level without edges.
- Loops and parallel edges are left out of every count, as layouts leave them out of `LmLevel>>connections`.
"
Class {
	#name : 'LmGraphProfile',
	#superclass : 'Object',
	#instVars : [
		'level',
		'degrees',
		'componentCount',
		'backEdgeCount',
		'layerSizes',
		'sharedLongEdgeCount'
	],
	#category : 'Laymina-Advisor-Advisor',
	#package : 'Laymina-Advisor',
	#tag : 'Advisor'
}

{ #category : 'examples' }
LmGraphProfile class >> exampleMinimumLayerWidth [
	"Inspect the lower bounds of the width of a layered drawing of the package dependencies, nodes 20 apart: 460 (the busiest package has 24 neighbors on one side, whose bends fill the next layer) and 180 with concentrated edges (the widest package)."

	<example>
	| profile |
	profile := self on: (LmLevel childrenOf: LmSugiyamaLayout samplePackages graph).
	^ {
		  (#plain -> (profile minimumLayerWidthGap: 20 concentrating: false)).
		  (#concentrated -> (profile minimumLayerWidthGap: 20 concentrating: true)) } inspect
]

{ #category : 'instances' }
LmGraphProfile class >> instanceCollectionHierarchy [
	"The profile of the level of a small class hierarchy: a forest of collection classes."

	<sampleInstance>
	^ self on: LmLevel instanceCollectionHierarchy
]

{ #category : 'instance creation' }
LmGraphProfile class >> on: aLevel [
	"Answer the profile of aLevel."

	^ self new setLevel: aLevel
]

{ #category : 'extents' }
LmGraphProfile >> averageExtent [
	"Answer the mean extent of the nodes, 0 @ 0 for an empty level."

	level isEmpty ifTrue: [ ^ 0 @ 0 ].
	^ (level nodes inject: 0 @ 0 into: [ :sum :each | sum + (level extentOf: each) ]) / self size
]

{ #category : 'shape' }
LmGraphProfile >> backEdgeCount [
	"Answer the number of connections that go back to a node being visited in a depth-first walk: those a layered layout reverses."

	^ backEdgeCount
]

{ #category : 'shape' }
LmGraphProfile >> backEdgeRatio [
	"Answer the share of connections going back (see backEdgeCount), 0 without edges."

	self hasEdges ifFalse: [ ^ 0 ].
	^ backEdgeCount / self edgeCount
]

{ #category : 'size' }
LmGraphProfile >> componentCount [
	"Answer the number of connected components, edges taken both ways."

	^ componentCount
]

{ #category : 'layers' }
LmGraphProfile >> depth [
	"Answer the number of layers of a longest-path layering, cycles broken: the length of the longest path, in nodes."

	^ layerSizes size
]

{ #category : 'size' }
LmGraphProfile >> edgeCount [
	"Answer the number of distinct connections, loops and parallel edges left out."

	^ level connections size
]

{ #category : 'size' }
LmGraphProfile >> hasEdges [

	^ self edgeCount > 0
]

{ #category : 'shape' }
LmGraphProfile >> hasHub [
	"Answer whether a node is joined to nine tenths of the other nodes at least, among two others or more."

	self size < 3 ifTrue: [ ^ false ].
	^ degrees anySatisfy: [ :each | each >= ((self size - 1) * 0.9) ]
]

{ #category : 'facts' }
LmGraphProfile >> hubCount [
	"Answer the number of nodes having many more neighbors than the others (see hubIndexes)."

	^ self hubIndexes size
]

{ #category : 'facts' }
LmGraphProfile >> hubCoverage [
	"Answer the share of the nodes that are hubs or neighbors of a hub, from 0 to 1."

	| covered |
	degrees ifEmpty: [ ^ 0 ].
	covered := IdentitySet new.
	self hubIndexes do: [ :each |
		| hub |
		hub := level nodes at: each.
		covered add: hub.
		covered addAll: (level neighborsOf: hub) ].
	^ covered size / degrees size
]

{ #category : 'facts' }
LmGraphProfile >> hubIndexes [
	"Answer the indexes of the hubs: nodes with four neighbors or more, and three times the average number of neighbors at least."

	| threshold |
	degrees ifEmpty: [ ^ #(  ) ].
	threshold := degrees sum / degrees size * 3 max: 4.
	^ (1 to: degrees size) select: [ :each | (degrees at: each) >= threshold ]
]

{ #category : 'shape' }
LmGraphProfile >> isForest [
	"Answer whether there is no cycle when edges are taken both ways: each component of k nodes has k - 1 edges."

	^ (degrees inject: 0 into: [ :sum :each | sum + each ]) / 2 = (self size - componentCount)
]

{ #category : 'shape' }
LmGraphProfile >> isRing [
	"Answer whether the level is a single cycle: connected, every node joined to exactly two others."

	^ componentCount = 1 and: [ degrees allSatisfy: [ :each | each = 2 ] ]
]

{ #category : 'extents' }
LmGraphProfile >> largestExtent [
	"Answer the largest width and the largest height of a node, each taken on its own."

	^ level nodes inject: 0 @ 0 into: [ :max :each | max max: (level extentOf: each) ]
]

{ #category : 'degrees' }
LmGraphProfile >> largestFanOut [
	"Answer the largest number of distinct successors of a node."

	^ level nodes inject: 0 into: [ :max :each | max max: (level successorsOf: each) size ]
]

{ #category : 'degrees' }
LmGraphProfile >> leafRatio [
	"Answer the share of nodes joined to one other node at most, 0 for an empty level."

	level isEmpty ifTrue: [ ^ 0 ].
	^ (degrees count: [ :each | each <= 1 ]) / self size
]

{ #category : 'accessing' }
LmGraphProfile >> level [

	^ level
]

{ #category : 'degrees' }
LmGraphProfile >> maximumDegree [
	"Answer the largest number of distinct neighbors of a node, edges taken both ways."

	^ degrees inject: 0 into: [ :max :each | max max: each ]
]

{ #category : 'initialization' }
LmGraphProfile >> measureLayers [
	"Break the cycles of my level as a layered layout does, counting the edges reversed, measure the layers of a longest-path layering, and count the long edges that could share their bends."

	| mapping acyclic layers counts |
	mapping := LmDepthFirstCycleRemover new acyclicConnectionsOf: level.
	backEdgeCount := mapping associations count: [ :each | each key ~= each value ].
	acyclic := (level connections collect: [ :each | mapping at: each ] as: OrderedCollection) removeDuplicates.
	layers := LmLongestPathLayerer new layersOf: level connections: acyclic.
	counts := Dictionary new.
	layers do: [ :each | counts at: each put: (counts at: each ifAbsent: [ 0 ]) + 1 ].
	layerSizes := (1 to: (counts keys inject: 0 into: [ :max :each | max max: each ])) collect: [ :each |
		              counts at: each ifAbsent: [ 0 ] ].
	sharedLongEdgeCount := self sharedCountOf: (acyclic select: [ :each | (layers at: each value) - (layers at: each key) > 1 ])
]

{ #category : 'measuring' }
LmGraphProfile >> minimumLayerWidthGap: aGap concentrating: aBoolean [
	"Answer a width no layered drawing of my level can go below, nodes and bends of a layer being at least aGap apart: the widest node, and, unless edges are concentrated, the room of the neighbors of the busiest node, since each of its k children (or parents) is in the next layer or passes through it as a bend, k items taking (k - 1) gaps. Concentrated edges share one bend per layer, so only the widest node counts."

	| widest |
	widest := level nodes inject: 0 into: [ :max :each | max max: (level extentOf: each) x ].
	aBoolean ifTrue: [ ^ widest ].
	^ level nodes
		  inject: widest
		  into: [ :max :each | max max: (((level successorsOf: each) size max: (level predecessorsOf: each) size) - 1 max: 0) * aGap ]
]

{ #category : 'initialization' }
LmGraphProfile >> setLevel: aLevel [
	"Measure once what needs a walk over aLevel; the other facts are cheap and computed when asked."

	level := aLevel.
	degrees := aLevel nodes collect: [ :each | (aLevel neighborsOf: each) size ] as: Array.
	componentCount := aLevel components size.
	self measureLayers
]

{ #category : 'private' }
LmGraphProfile >> sharedCountOf: aCollectionOfConnections [
	"Answer how many of aCollectionOfConnections share their source or their target with another of them."

	| bySource byTarget |
	bySource := aCollectionOfConnections groupedBy: [ :each | each key ].
	byTarget := aCollectionOfConnections groupedBy: [ :each | each value ].
	^ aCollectionOfConnections count: [ :each | (bySource at: each key) size > 1 or: [ (byTarget at: each value) size > 1 ] ]
]

{ #category : 'measuring' }
LmGraphProfile >> sharedLongEdgeCount [
	"Answer how many edges cross a layer of a longest-path layering and share an end with another such edge: the edges a layered layout can concentrate (LmSugiyamaLayout>>concentrates:)."

	^ sharedLongEdgeCount
]

{ #category : 'accessing' }
LmGraphProfile >> size [
	"Answer the number of nodes."

	^ level size
]

{ #category : 'layers' }
LmGraphProfile >> widestLayerSize [
	"Answer the number of nodes of the most crowded layer of a longest-path layering."

	^ layerSizes inject: 0 into: [ :max :each | max max: each ]
]
