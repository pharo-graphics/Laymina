"
I am the working structure of `LmSugiyamaLayout`: the layers of a level, top to bottom, each an ordered row of vertices. Vertices are the nodes of the level plus an `LmDummyVertex` for each layer a long connection crosses; each acyclic connection becomes a chain of vertices.

## Examples

```
LmLayering exampleLayers
```

## Design Rationale

- With dummy vertices every segment joins consecutive layers, so crossing reduction and coordinate assignment only reason about adjacent rows, and the dummies give the bends of long edges.
- **Vertices kept in order** (`keepInOrder:`): groups of vertices of one layer that must stay left to right in a given order, for the edge order of `LmSugiyamaLayout`. `layerAt:put:` puts them back in their order in the places they take, so a crossing reducer obeys without knowing it; one that swaps neighbors asks `keepsOrderOf:and:` first. A vertex belongs to one group at most, so groups never conflict.
- **Grouped segments** (`group:`): the segments of a connection whose ends are in one group of `LmSugiyamaLayout`. `weightBetween:and:` multiplies their weight by `groupWeightFactor` (100, as dot), so crossing reduction keeps them short; coordinate assignment asks `isGrouped:with:` to align them first.
- **Clusters** (`clusters:`, backlog E11): told the clusters of an `LmClusteredLevel`, I know the cluster holding each vertex (`clusterOf:`): a node, its parent cluster; a dummy, the deepest cluster holding both ends of its edge, so the bends of an edge between two subclusters stay in their common parent. Each cluster spans the layers of what it holds, and its padding is added to the gap before its first layer and after its last one (`extraGapBelow:`, read by `LmCoordinateAssigner>>centersFrom:of:layerGap:`):

```
   layer 1   a                  gap = layerGap
   ........................     + padding of B (B starts at 2)
   layer 2   +-B--------+
             |  c   .   |       . = dummy of c -> e: in B
   layer 3   |  d   .   |       a dummy of a -> e would be
   layer 4   |  e       |           outside B (common cluster: none)
             +----------+
   ........................     + padding of B (B ends at 4)
   layer 5   f
```

- **Contiguous clusters** (step 4 of E11): once told the clusters, `layerAt:put:` gathers the vertices of each cluster in one block, recursively, whatever order a crossing reducer gives: each block goes where its vertices are on average. `keepsOrderOf:and:` forbids swapping two vertices of different clusters, so transposing never splits a block. After crossing reduction, `settleClusterOrder` ranks sibling clusters by the mean relative position of their vertices over all layers and keeps that order in every layer:

```
   given by a reducer      gathered            settled (B left of D
   c1 d1 c2 d2             [c1 c2] [d1 d2]     in every layer)
   d3 c3                   [d3] [c3]           [c3] [d3]
```

- `crossingCount` counts crossings exactly. Between two layers, the segments are sorted by their upper then lower end; a crossing is then a pair whose lower ends come in the wrong order, counted with an accumulator (Fenwick) tree over the positions of the lower layer, after Barth, Juenger and Mutzel (2004): about E log V per pair of layers instead of E squared.

## Usage

`LmSugiyamaLayout>>placeComponent:clusters:` creates me with `level:layers:connections:`, then gives me the clusters, if any, with `clusters:`; the crossing reducer reorders my layers with `layerAt:put:`; the coordinate assigner reads me; `chainOf:` gives the bends of an edge and `weightBetween:and:` the weight of a segment (that of its edges, dummies included). I live for one placement.
"
Class {
	#name : 'LmLayering',
	#superclass : 'Object',
	#instVars : [
		'level',
		'layers',
		'layerOf',
		'extents',
		'successors',
		'predecessors',
		'chains',
		'dummyWeights',
		'orderedGroups',
		'groupedSegments',
		'clusterOf',
		'extraGaps',
		'clusteredLevel',
		'siblingRanks'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmLayering class >> exampleLayers [
	"Inspect the layers of a small graph with a long edge: the middle layer holds b and a dummy vertex."

	<example>
	^ self instanceWithLongEdge layers inspect
]

{ #category : 'instances' }
LmLayering class >> instanceWithLongEdge [
	"Three layers a, b, c, with an edge from a to c going through a dummy vertex in the middle layer."

	<sampleInstance>
	| graph level |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #a #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	level := LmLevel childrenOf: graph.
	^ self
		  level: level
		  layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		  connections: level connections
]

{ #category : 'instance creation' }
LmLayering class >> level: aLevel layers: aDictionary connections: aCollection [
	"Answer the layering of aLevel whose nodes sit in the layers of aDictionary (node -> layer number), joined by the acyclic connections of aCollection. Connections spanning several layers go through one dummy vertex per crossed layer."

	^ self new setLevel: aLevel layers: aDictionary connections: aCollection
]

{ #category : 'crossings' }
LmLayering >> add: anIndex to: aTree [

	| index |
	index := anIndex.
	[ index <= aTree size ] whileTrue: [
		aTree at: index put: (aTree at: index) + 1.
		index := index + (index bitAnd: index negated) ]
]

{ #category : 'initialization' }
LmLayering >> addChainFor: aConnection [

	| chain weight |
	chain := OrderedCollection with: aConnection key.
	weight := level weightBetween: aConnection key and: aConnection value.
	(layerOf at: aConnection key) + 1 to: (layerOf at: aConnection value) - 1 do: [ :each |
		| dummy |
		dummy := LmDummyVertex new.
		self addVertex: dummy extent: 0 @ 0 layer: each.
		dummyWeights at: dummy put: weight.
		chain add: dummy ].
	chain add: aConnection value.
	chain overlappingPairsDo: [ :upper :lower |
		(successors at: upper) add: lower.
		(predecessors at: lower) add: upper ].
	chains at: aConnection put: chain asArray
]

{ #category : 'initialization' }
LmLayering >> addVertex: aVertex extent: aPoint layer: anInteger [

	layerOf at: aVertex put: anInteger.
	extents at: aVertex put: aPoint.
	successors at: aVertex put: OrderedCollection new.
	predecessors at: aVertex put: OrderedCollection new.
	(layers at: anInteger) add: aVertex
]

{ #category : 'private' }
LmLayering >> arrange: aSequence under: aCluster positions: aDictionary [
	"Answer the vertices of aSequence, all held by aCluster (nil for none), ordered as blocks: one per vertex directly held by aCluster, one per subcluster."

	| parts |
	parts := self partsOf: aSequence under: aCluster.
	^ (self orderOfParts: parts positions: aDictionary) flatCollect: [ :child |
		  (self isCluster: child)
			  ifTrue: [ self arrange: (parts at: child) under: child positions: aDictionary ]
			  ifFalse: [ { child } ] ]
]

{ #category : 'accessing' }
LmLayering >> chainOf: aConnection [
	"Answer the vertices aConnection goes through, from its source to its target."

	^ chains at: aConnection
]

{ #category : 'private' }
LmLayering >> childOf: aCluster toward: aVertex [
	"Answer aVertex when aCluster holds it directly, otherwise the cluster just below aCluster holding it."

	| cluster |
	cluster := self clusterOf: aVertex.
	cluster == aCluster ifTrue: [ ^ aVertex ].
	[ (clusteredLevel clusterOf: cluster) == aCluster ] whileFalse: [ cluster := clusteredLevel clusterOf: cluster ].
	^ cluster
]

{ #category : 'clusters' }
LmLayering >> clusterOf: aVertex [
	"Answer the cluster holding aVertex; nil when there is none or when I was given no clusters."

	^ clusterOf ifNotNil: [ clusterOf at: aVertex ifAbsent: [ nil ] ]
]

{ #category : 'clusters' }
LmLayering >> clusters: aClusteredLevel [
	"Give each vertex the cluster of aClusteredLevel holding it (a dummy, the deepest cluster holding both ends of its edge), grow the gaps between layers by the padding of the clusters starting or ending there, and keep from now on the vertices of each cluster together in every layer."

	clusteredLevel := aClusteredLevel.
	clusterOf := IdentityDictionary new.
	level nodes do: [ :each | clusterOf at: each put: (aClusteredLevel clusterOf: each) ].
	chains do: [ :chain |
		| cluster |
		cluster := aClusteredLevel commonClusterOf: chain first and: chain last.
		2 to: chain size - 1 do: [ :index | clusterOf at: (chain at: index) put: cluster ] ].
	self growGapsAroundClustersOf: aClusteredLevel.
	self putLayersBack
]

{ #category : 'crossings' }
LmLayering >> crossingCount [
	"Answer how many pairs of segments cross between consecutive layers."

	^ (1 to: layers size - 1) inject: 0 into: [ :sum :each | sum + (self crossingCountBelow: each) ]
]

{ #category : 'crossings' }
LmLayering >> crossingCountBelow: anInteger [
	"Two segments between layer anInteger and the next cross when their ends are in opposite orders. The segments are sorted by their upper then lower end; each crossing is then a pair whose lower ends come in the wrong order, counted with an accumulator tree over the positions of the lower layer (Barth, Juenger and Mutzel): about E log V instead of E squared."

	| lowerIndex segments tree count |
	lowerIndex := IdentityDictionary new.
	(layers at: anInteger + 1) doWithIndex: [ :each :index | lowerIndex at: each put: index ].
	segments := OrderedCollection new.
	(layers at: anInteger) do: [ :each |
		segments addAll: ((successors at: each) collect: [ :lower | lowerIndex at: lower ] as: Array) sort ].
	tree := Array new: lowerIndex size withAll: 0.
	count := 0.
	segments doWithIndex: [ :lower :inserted |
		count := count + (inserted - 1) - (self sumUpTo: lower in: tree).
		self add: lower to: tree ].
	^ count
]

{ #category : 'accessing' }
LmLayering >> extentOf: aVertex [

	^ extents at: aVertex
]

{ #category : 'clusters' }
LmLayering >> extraGapBelow: aLayerIndex [
	"Answer the room cluster borders need between the layer at aLayerIndex and the next one, besides the layer gap."

	^ extraGaps ifNil: [ 0 ] ifNotNil: [ extraGaps at: aLayerIndex ifAbsent: [ 0 ] ]
]

{ #category : 'private' }
LmLayering >> gathered: anArray [
	"Answer the vertices of anArray, a layer, with the vertices of each cluster in one block, recursively: each block goes where its vertices are on average, and sibling clusters follow their rank once settled (settleClusterOrder)."

	| positions |
	clusteredLevel ifNil: [ ^ anArray ].
	positions := IdentityDictionary new.
	anArray doWithIndex: [ :each :index | positions at: each put: index ].
	^ (self arrange: anArray under: nil positions: positions) asArray
]

{ #category : 'grouping' }
LmLayering >> group: aConnection [
	"Mark the segments of the chain of aConnection as grouped: its ends are in one group, so its edge weighs more in crossing reduction and coordinate assignment keeps it straight."

	(chains at: aConnection) overlappingPairsDo: [ :upper :lower |
		(groupedSegments at: upper ifAbsentPut: [ IdentitySet new ]) add: lower.
		(groupedSegments at: lower ifAbsentPut: [ IdentitySet new ]) add: upper ]
]

{ #category : 'grouping' }
LmLayering >> groupWeightFactor [
	"Answer how many times more a grouped segment weighs: dot's factor for edges inside a group."

	^ 100
]

{ #category : 'private' }
LmLayering >> growGapBelow: aLayerIndex by: aNumber [

	extraGaps at: aLayerIndex put: (self extraGapBelow: aLayerIndex) + aNumber
]

{ #category : 'private' }
LmLayering >> growGapsAroundClustersOf: aClusteredLevel [
	"Each cluster spans the layers of the vertices it holds, its subclusters included; its padding is added below the layer before its first one and below its last one."

	| firsts lasts |
	firsts := IdentityDictionary new.
	lasts := IdentityDictionary new.
	clusterOf keysAndValuesDo: [ :vertex :directCluster |
		| cluster layer |
		cluster := directCluster.
		layer := layerOf at: vertex.
		[ cluster isNil ] whileFalse: [
			firsts at: cluster put: ((firsts at: cluster ifAbsent: [ layer ]) min: layer).
			lasts at: cluster put: ((lasts at: cluster ifAbsent: [ layer ]) max: layer).
			cluster := aClusteredLevel clusterOf: cluster ] ].
	extraGaps := IdentityDictionary new.
	firsts keysAndValuesDo: [ :cluster :first |
		first > 1 ifTrue: [ self growGapBelow: first - 1 by: cluster padding ].
		self growGapBelow: (lasts at: cluster) by: cluster padding ]
]

{ #category : 'ordering' }
LmLayering >> inOrder: anArray [
	"Answer a copy of anArray, a layer, with the vertices kept in order put back in their order, in the places they take."

	| layer groups |
	layer := anArray copy.
	groups := IdentitySet new.
	layer do: [ :each | orderedGroups at: each ifPresent: [ :group | groups add: group ] ].
	groups do: [ :group |
		| places |
		places := (group collect: [ :each | layer identityIndexOf: each ]) sorted.
		places with: group do: [ :place :each | layer at: place put: each ] ].
	^ layer
]

{ #category : 'private' }
LmLayering >> isCluster: anObject [

	^ clusteredLevel clusters identityIncludes: anObject
]

{ #category : 'grouping' }
LmLayering >> isGrouped: aVertex with: anotherVertex [
	"Answer whether the segment joining two vertices of consecutive layers belongs to a grouped connection."

	^ (groupedSegments at: aVertex ifAbsent: [ ^ false ]) includes: anotherVertex
]

{ #category : 'ordering' }
LmLayering >> isKeptInOrder: aVertex [

	^ orderedGroups includesKey: aVertex
]

{ #category : 'ordering' }
LmLayering >> keepInOrder: aSequenceOfVertices [
	"From now on, keep the vertices of aSequenceOfVertices, all in one layer, left to right in that order, whatever order crossing reduction gives the layer; a vertex already kept in order with others is left out. The layer is put in that order at once."

	| group index |
	group := aSequenceOfVertices reject: [ :each | self isKeptInOrder: each ].
	group size < 2 ifTrue: [ ^ self ].
	index := layerOf at: group first.
	1 to: group size do: [ :each | orderedGroups at: (group at: each) put: group ].
	self layerAt: index put: (layers at: index)
]

{ #category : 'ordering' }
LmLayering >> keepsOrderOf: aVertex and: anotherVertex [
	"Answer whether aVertex and anotherVertex must keep their order: they are in different clusters, so swapping them would split a cluster, or they are kept in order together."

	(self clusterOf: aVertex) == (self clusterOf: anotherVertex) ifFalse: [ ^ true ].
	^ (orderedGroups at: aVertex ifAbsent: [ ^ false ]) == (orderedGroups at: anotherVertex ifAbsent: [ ^ false ])
]

{ #category : 'accessing' }
LmLayering >> layerAt: anInteger put: aSequence [
	"Put aSequence as layer anInteger, the vertices of each cluster gathered in one block (clusters:), the vertices kept in order (keepInOrder:) put back in their order."

	layers at: anInteger put: (self inOrder: (self gathered: aSequence asArray)) asOrderedCollection
]

{ #category : 'accessing' }
LmLayering >> layers [
	"Answer the layers from top to bottom; each one is an ordered collection of vertices, nodes or dummies, from left to right."

	^ layers
]

{ #category : 'accessing' }
LmLayering >> level [

	^ level
]

{ #category : 'private' }
LmLayering >> orderOfParts: anOrderedDictionary positions: aDictionary [
	"Answer the keys of anOrderedDictionary sorted by the mean position of their vertices, then with the clusters among them in the order of their rank once settled."

	| keys children clusterSlots |
	keys := IdentityDictionary new.
	anOrderedDictionary keysAndValuesDo: [ :child :vertices |
		keys at: child put: (vertices inject: 0 into: [ :sum :each | sum + (aDictionary at: each) ]) / vertices size ].
	children := anOrderedDictionary keys asArray sort: [ :a :b | (keys at: a) <= (keys at: b) ].
	siblingRanks ifNil: [ ^ children ].
	clusterSlots := (1 to: children size) select: [ :index | self isCluster: (children at: index) ].
	clusterSlots
		with:
		((clusterSlots collect: [ :index | children at: index ] as: Array) sort: [ :a :b | (siblingRanks at: a) <= (siblingRanks at: b) ])
		do: [ :index :cluster | children at: index put: cluster ].
	^ children
]

{ #category : 'private' }
LmLayering >> partsOf: aSequence under: aCluster [
	"Answer an OrderedDictionary from each vertex directly held by aCluster, or subcluster of it, to the vertices of aSequence it stands for."

	| parts |
	parts := OrderedDictionary new.
	aSequence do: [ :each | (parts at: (self childOf: aCluster toward: each) ifAbsentPut: [ OrderedCollection new ]) add: each ].
	^ parts
]

{ #category : 'accessing' }
LmLayering >> predecessorsOf: aVertex [

	^ predecessors at: aVertex
]

{ #category : 'private' }
LmLayering >> putLayersBack [

	1 to: layers size do: [ :each | self layerAt: each put: (layers at: each) ]
]

{ #category : 'initialization' }
LmLayering >> setLevel: aLevel layers: aDictionary connections: aCollection [

	| layerCount |
	level := aLevel.
	layerOf := IdentityDictionary new.
	extents := IdentityDictionary new.
	successors := IdentityDictionary new.
	predecessors := IdentityDictionary new.
	chains := Dictionary new.
	dummyWeights := IdentityDictionary new.
	orderedGroups := IdentityDictionary new.
	groupedSegments := IdentityDictionary new.
	layerCount := aDictionary inject: 1 into: [ :max :each | max max: each ].
	layers := (1 to: layerCount) collect: [ :each | OrderedCollection new ].
	aLevel nodes do: [ :each | self addVertex: each extent: (aLevel extentOf: each) layer: (aDictionary at: each) ].
	aCollection do: [ :each | self addChainFor: each ]
]

{ #category : 'clusters' }
LmLayering >> settleClusterOrder [
	"Give sibling clusters one order, the same in every layer, so that their rectangles can be side by side: each cluster ranks by the mean relative position of the vertices it holds, in all layers. Called once crossing reduction is over."

	| sums counts |
	clusteredLevel ifNil: [ ^ self ].
	sums := IdentityDictionary new.
	counts := IdentityDictionary new.
	layers do: [ :layer |
		layer doWithIndex: [ :vertex :index |
			| cluster |
			cluster := self clusterOf: vertex.
			[ cluster isNil ] whileFalse: [
				sums at: cluster put: (sums at: cluster ifAbsent: [ 0 ]) + (index - 0.5 / layer size).
				counts at: cluster put: (counts at: cluster ifAbsent: [ 0 ]) + 1.
				cluster := clusteredLevel clusterOf: cluster ] ] ].
	siblingRanks := IdentityDictionary new.
	sums keysAndValuesDo: [ :cluster :sum | siblingRanks at: cluster put: sum / (counts at: cluster) ].
	self putLayersBack
]

{ #category : 'accessing' }
LmLayering >> successorsOf: aVertex [

	^ successors at: aVertex
]

{ #category : 'crossings' }
LmLayering >> sumUpTo: anIndex in: aTree [
	"Answer how many positions up to anIndex were added to aTree (a Fenwick tree)."

	| index sum |
	index := anIndex.
	sum := 0.
	[ index > 0 ] whileTrue: [
		sum := sum + (aTree at: index).
		index := index - (index bitAnd: index negated) ].
	^ sum
]

{ #category : 'accessing' }
LmLayering >> vertexCount [

	^ layers inject: 0 into: [ :sum :each | sum + each size ]
]

{ #category : 'accessing' }
LmLayering >> weightBetween: aVertex and: anotherVertex [
	"Answer the weight of the segment joining two vertices of consecutive layers: the weight of the edges between the two nodes, or of the edges whose chain goes through a dummy vertex, times groupWeightFactor for a grouped segment."

	| weight |
	weight := dummyWeights
		          at: aVertex
		          ifAbsent: [ dummyWeights at: anotherVertex ifAbsent: [ level weightBetween: aVertex and: anotherVertex ] ].
	^ (self isGrouped: aVertex with: anotherVertex)
		  ifTrue: [ weight * self groupWeightFactor ]
		  ifFalse: [ weight ]
]
