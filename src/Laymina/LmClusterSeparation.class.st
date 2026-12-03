"
I move clusters apart once `LmSugiyamaLayout` has given every vertex its coordinates (step 5 of backlog E11): in every layer, each vertex ends at least the node gap away from what comes before it, a cluster counting with its padding and its width over all its layers.

```
   before                          after
   1  +-B---------+                1  +-B---------+
      | b1  b2 b3 |                   | b1  b2 b3 |
   2  | b4  +-D---|---+            2  | b4        |  +-D---+
   3  | b5  | d1  |   |            3  | b5        |  | d1  |
      +-----|-----+   |               +-----------+  |     |
            +---------+                              +-----+
   D overlaps B: in layer 3, d1 is right of b5 but
   left of B's right border (set by b3 in layer 1);
   D moves right as a whole, in every layer
```

## Examples

```
LmClusterSeparation exampleOverlappingClusters
```

## Design Rationale

- I work after Brandes-Koepf rather than inside it (dot puts border vertices in the coordinate phase): a pass after it always separates clusters and leaves the coordinate assigners unchanged, at the cost of wider drawings when many edges cross clusters.
- I only move things right, in the order the layering settled (`LmLayering>>settleClusterOrder`): what is left of a cluster in one layer is never right of it in another, so each move is final for what is on its left and the passes end.
- When a vertex opens a cluster after its left neighbor, the whole outermost cluster it opens moves, in every layer, so its vertices keep their places inside it.
- A cluster takes a place in every layer of its span thanks to the fillers of `LmLayering>>clusters:`; without them, two clusters whose layers interleave would never meet in a layer and could overlap.

## Usage

1. `LmLayering>>separateClustersIn:gap:` creates me with `layering:centers:gap:` and sends `run`.
2. I change the centers I was given (vertex -> center) in place, and I am thrown away.

## Implementation Notes

- I cache the clusters holding each vertex and the vertices of each cluster, descendants included, once.
- The span of each cluster (left @ right, padding included) is computed once per pass, then kept up to date after each move: a cluster that moves, and its subclusters, shift by the same amount; the clusters holding what moved can only grow to the right. A span may thus stay a little wider than it is, which only moves things a little further.
"
Class {
	#name : 'LmClusterSeparation',
	#superclass : 'Object',
	#instVars : [
		'layering',
		'centers',
		'gap',
		'clustersOfVertex',
		'verticesOfCluster',
		'ranges'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmClusterSeparation class >> exampleOverlappingClusters [
	"Inspect the centers of nested boxes after separation: box D, overlapping node c before, is moved right of it."

	<example>
	^ self instanceOverlappingClusters
		  run;
		  inspect
]

{ #category : 'instances' }
LmClusterSeparation class >> instanceOverlappingClusters [
	"A separation of the nested boxes of LmClusteredLevel class>>instanceNestedBoxes, with the coordinates of Brandes and Koepf, not run yet: box D overlaps node c of box B."

	<sampleInstance>
	| clustered level layering |
	clustered := LmClusteredLevel instanceNestedBoxes.
	level := clustered level.
	layering := LmLayering
		            level: level
		            layers: (LmNetworkSimplexLayerer new layersOf: level connections: level connections)
		            connections: level connections.
	layering clusters: clustered.
	^ self layering: layering centers: (LmBrandesKoepfCoordinateAssigner new centersOf: layering nodeGap: 20 layerGap: 40) gap: 20
]

{ #category : 'instance creation' }
LmClusterSeparation class >> layering: aLayering centers: aDictionary gap: aNumber [

	^ self new
		  setLayering: aLayering centers: aDictionary gap: aNumber;
		  yourself
]

{ #category : 'accessing' }
LmClusterSeparation >> centers [

	^ centers
]

{ #category : 'private' }
LmClusterSeparation >> clustersHolding: aCluster [
	"Answer the clusters holding aCluster, from the innermost."

	| clusters cluster |
	clusters := OrderedCollection new.
	cluster := layering clusteredLevel clusterOf: aCluster.
	[ cluster isNil ] whileFalse: [
		clusters add: cluster.
		cluster := layering clusteredLevel clusterOf: cluster ].
	^ clusters
]

{ #category : 'private' }
LmClusterSeparation >> computeRanges [
	"Compute the span (left @ right) of each cluster over all its layers, subclusters included, grown by its padding."

	| spans |
	spans := IdentityDictionary new.
	clustersOfVertex keysAndValuesDo: [ :vertex :clusters |
		clusters ifNotEmpty: [
			| first |
			first := clusters first.
			spans at: first put: (self span: (spans at: first ifAbsent: [ nil ]) with: (self leftOf: vertex) @ (self rightOf: vertex)) ] ].
	ranges := IdentityDictionary new.
	layering clusteredLevel clustersDeepestFirst do: [ :each |
		spans at: each ifPresent: [ :span |
			| range parent |
			range := span x - each padding @ (span y + each padding).
			ranges at: each put: range.
			parent := layering clusteredLevel clusterOf: each.
			parent ifNotNil: [ spans at: parent put: (self span: (spans at: parent ifAbsent: [ nil ]) with: range) ] ] ]
]

{ #category : 'private' }
LmClusterSeparation >> growRangesOf: aSequenceOfClusters beyond: aNumber [
	"Grow to the right the span of each cluster of aSequenceOfClusters, from the innermost, so that it ends at least its padding beyond aNumber and beyond the clusters inside it."

	| bound |
	bound := aNumber.
	aSequenceOfClusters do: [ :each |
		| range |
		range := ranges at: each.
		bound := range y max: bound + each padding.
		ranges at: each put: range x @ bound ]
]

{ #category : 'private' }
LmClusterSeparation >> leftOf: aVertex [

	^ (centers at: aVertex) x - ((layering extentOf: aVertex) x / 2)
]

{ #category : 'private' }
LmClusterSeparation >> move: aVertex after: itsLeftNeighbor by: aNumber [
	"Move aVertex right by aNumber, or the outermost cluster it opens after its left neighbor, in every layer; keep the spans up to date."

	| leftClusters opened |
	leftClusters := clustersOfVertex at: itsLeftNeighbor.
	opened := (clustersOfVertex at: aVertex) reject: [ :each | leftClusters identityIncludes: each ].
	opened ifEmpty: [ self moveVertex: aVertex by: aNumber ] ifNotEmpty: [ self moveCluster: opened last by: aNumber ]
]

{ #category : 'private' }
LmClusterSeparation >> moveCluster: aCluster by: aNumber [
	"Move every vertex of aCluster right by aNumber: the spans of aCluster and of the clusters inside it move with them, those of the clusters holding it grow."

	| moved |
	moved := IdentitySet new.
	(verticesOfCluster at: aCluster) do: [ :vertex |
		| clusters |
		centers at: vertex put: (centers at: vertex) + (aNumber @ 0).
		clusters := clustersOfVertex at: vertex.
		moved addAll: (clusters first: (clusters identityIndexOf: aCluster)) ].
	moved do: [ :each | ranges at: each put: (ranges at: each) + (aNumber @ aNumber) ].
	self growRangesOf: (self clustersHolding: aCluster) beyond: (ranges at: aCluster) y
]

{ #category : 'private' }
LmClusterSeparation >> moveVertex: aVertex by: aNumber [

	centers at: aVertex put: (centers at: aVertex) + (aNumber @ 0).
	self growRangesOf: (clustersOfVertex at: aVertex) beyond: (self rightOf: aVertex)
]

{ #category : 'running' }
LmClusterSeparation >> pass [
	"Make one pass over the layers, left to right; answer whether anything moved."

	| moved |
	self computeRanges.
	moved := false.
	layering layers do: [ :layer |
		layer overlappingPairsDo: [ :left :right |
			| shift |
			shift := gap + (self shiftOf: right after: left).
			shift > 0.001 ifTrue: [
				self move: right after: left by: shift.
				moved := true ] ] ].
	^ moved
]

{ #category : 'private' }
LmClusterSeparation >> rightOf: aVertex [

	^ (centers at: aVertex) x + ((layering extentOf: aVertex) x / 2)
]

{ #category : 'running' }
LmClusterSeparation >> run [
	"Make passes until nothing moves; capped by the number of vertices, which the passes never need."

	| passes |
	passes := 0.
	[
		passes := passes + 1.
		self pass and: [ passes <= clustersOfVertex size ] ] whileTrue
]

{ #category : 'initialization' }
LmClusterSeparation >> setLayering: aLayering centers: aDictionary gap: aNumber [

	layering := aLayering.
	centers := aDictionary.
	gap := aNumber.
	clustersOfVertex := IdentityDictionary new.
	verticesOfCluster := IdentityDictionary new.
	layering layers do: [ :layer |
		layer do: [ :vertex |
			| clusters |
			clusters := layering clustersOf: vertex.
			clustersOfVertex at: vertex put: clusters asArray.
			clusters do: [ :each | (verticesOfCluster at: each ifAbsentPut: [ OrderedCollection new ]) add: vertex ] ] ]
]

{ #category : 'private' }
LmClusterSeparation >> shiftOf: aVertex after: itsLeftNeighbor [
	"Answer how far aVertex, with the clusters it opens, must move right to touch, with no gap, its left neighbor and the clusters that neighbor closes."

	| leftClusters rightClusters bound shift opened |
	leftClusters := clustersOfVertex at: itsLeftNeighbor.
	rightClusters := clustersOfVertex at: aVertex.
	bound := self rightOf: itsLeftNeighbor.
	leftClusters do: [ :each | (rightClusters identityIncludes: each) ifFalse: [ bound := bound max: (ranges at: each) y ] ].
	opened := rightClusters reject: [ :each | leftClusters identityIncludes: each ].
	shift := bound + (opened inject: 0 into: [ :sum :each | sum + each padding ]) - (self leftOf: aVertex).
	opened do: [ :each | shift := shift max: bound - (ranges at: each) x ].
	^ shift
]

{ #category : 'private' }
LmClusterSeparation >> span: aPointOrNil with: aPoint [

	^ aPointOrNil ifNil: [ aPoint ] ifNotNil: [ (aPointOrNil x min: aPoint x) @ (aPointOrNil y max: aPoint y) ]
]
