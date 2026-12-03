"
I am the answer of a layout to an `LmClusteredLevel`: the `LmPlacement` of its members, and the rectangle of each cluster, all in the coordinates of the container being laid out (backlog E11).

```
   +-B (padding p)------------+     B = members of B, merged,
   |  p                       |         with its subclusters,
   |  +-----+    +-D-------+  |         then grown by p on
   |  |  c  |    |  d   e  |  |         every side
   |  +-----+    +---------+  |
   +--------------------------+     D is computed before B
```

## Examples

```
LmClusteredPlacement exampleNestedBoxes
```

## Design Rationale

- A cluster rectangle is computed from its members and subclusters, deepest first, so a parent always encloses its children whatever the layout did.
- I do not prevent clusters from overlapping: that is the job of the layout (`LmSugiyamaLayout` keeps clusters contiguous and moves them apart, see `LmLayering`). With a layout that ignores clusters, two cluster rectangles may overlap.

## Usage

1. `LmLayout>>placeClustered:` creates me with `placement:clusters:` once its placement of the members is done.
2. `LmLayoutEngine>>layOutClustered:with:clusters:` moves me (`translateBy:`), reads my `bounds`, the bounds of each member and cluster (`boundsOf:`) and the waypoints of each edge (`waypointsOf:`).

I am mutable only through `translateBy:`, and serve one computation.
"
Class {
	#name : 'LmClusteredPlacement',
	#superclass : 'Object',
	#instVars : [
		'placement',
		'clusterBounds'
	],
	#category : 'Laymina-Engine',
	#package : 'Laymina',
	#tag : 'Engine'
}

{ #category : 'examples' }
LmClusteredPlacement class >> exampleNestedBoxes [
	"Inspect a clustered placement: the members placed as one level and the rectangle of each cluster."

	<example>
	^ self instanceNestedBoxes inspect
]

{ #category : 'instances' }
LmClusteredPlacement class >> instanceNestedBoxes [
	"The placement of LmClusteredLevel class>>instanceNestedBoxes in layers, with the rectangles of B and D around their members."

	<sampleInstance>
	| level |
	level := LmClusteredLevel instanceNestedBoxes.
	^ self placement: (LmSugiyamaLayout new place: level level) clusters: level
]

{ #category : 'instance creation' }
LmClusteredPlacement class >> placement: aPlacement clusters: aClusteredLevel [

	^ self new
		  setPlacement: aPlacement clusters: aClusteredLevel;
		  yourself
]

{ #category : 'accessing' }
LmClusteredPlacement >> bounds [
	"Answer the rectangle enclosing the members, the waypoints and the clusters."

	^ clusterBounds inject: placement bounds into: [ :merged :each | merged merge: each ]
]

{ #category : 'accessing' }
LmClusteredPlacement >> boundsOf: aNode [
	"Answer the rectangle of aNode, a member or a cluster."

	^ clusterBounds at: aNode ifAbsent: [ placement boundsOf: aNode ]
]

{ #category : 'initialization' }
LmClusteredPlacement >> setPlacement: aPlacement clusters: aClusteredLevel [

	placement := aPlacement.
	clusterBounds := IdentityDictionary new.
	aClusteredLevel clustersDeepestFirst do: [ :each |
		clusterBounds
			at: each
			put:
			((Rectangle merging: ((aClusteredLevel childrenOf: each) collect: [ :child | self boundsOf: child ])) expandBy: each padding) ]
]

{ #category : 'transforming' }
LmClusteredPlacement >> translateBy: aPoint [
	"Move every member, waypoint and cluster by aPoint."

	placement translateBy: aPoint.
	clusterBounds keysAndValuesDo: [ :cluster :rectangle | clusterBounds at: cluster put: (rectangle translateBy: aPoint) ]
]

{ #category : 'accessing' }
LmClusteredPlacement >> waypointsOf: anEdge [

	^ placement waypointsOf: anEdge
]
