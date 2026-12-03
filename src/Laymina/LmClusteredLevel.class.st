"
I am what a layout sees when it lays out a container together with nested containers, its clusters (backlog E11): one `LmLevel` over all the members (the nodes that are not clusters), plus the tree of clusters holding them.

```
   container                     my level: a, c, d, e (flat)
   +---------------------+       my clusters: B (holds c, D), D (holds d, e)
   |  a                  |
   |  +-B-------------+  |       a --> c   a --> d   c --> e
   |  |  c            |  |       all go to the layout, which places
   |  |  +-D-------+  |  |       a, c, d, e as one graph, then draws
   |  |  |  d   e  |  |  |       B and D around their members
   |  |  +---------+  |  |
   |  +---------------+  |
   +---------------------+
```

## Examples

```
LmClusteredLevel exampleNestedBoxes
```

## Design Rationale

- The members form an ordinary `LmLevel`, so every layout and phase that places one level can place them unchanged; only the clusters are new, and they are kept beside the level instead of in it.
- A member is a leaf or an opaque box: a container whose layout does not take part in clusters. The engine lays out an opaque box alone first, so the level only needs its extent.
- Only the edges whose two ends are members are in the level. An edge to a node inside an opaque box is routed but does not place anything yet.

## Usage

1. `LmLayoutEngine>>layOutClustered:with:clusters:` creates me with `container:clusters:members:extents:edges:` when the layout of a container answers clusters (`LmLayout>>clusteredContainersBelow:`).
2. The engine gives me to `LmLayout>>placeClustered:`; `LmClusteredPlacement` asks me the clusters deepest first (`clustersDeepestFirst`) and the children of each (`childrenOf:`); `LmLayering>>clusters:` asks the cluster directly holding a node (`clusterOf:`) and the deepest one holding two nodes (`commonClusterOf:and:`).

I am immutable once created and serve one computation.

## Invariants and Assumptions

- Every cluster lies below my container, and the parent of every cluster is either my container or another of my clusters.
- Every member has my container or one of my clusters as parent.
"
Class {
	#name : 'LmClusteredLevel',
	#superclass : 'Object',
	#instVars : [
		'container',
		'clusters',
		'level',
		'clusterSet'
	],
	#category : 'Laymina-Engine',
	#package : 'Laymina',
	#tag : 'Engine'
}

{ #category : 'instance creation' }
LmClusteredLevel class >> container: aContainer clusters: aCollection level: aLevel [

	^ self new
		  setContainer: aContainer clusters: aCollection level: aLevel;
		  yourself
]

{ #category : 'examples' }
LmClusteredLevel class >> exampleNestedBoxes [
	"Inspect the clustered level of a graph with two nested boxes: the flat level of its members and its clusters."

	<example>
	^ self instanceNestedBoxes inspect
]

{ #category : 'instances' }
LmClusteredLevel class >> instanceNestedBoxes [
	"The clustered level of LmGraph class>>instanceNestedClusters: members a, c, d, e, and the clusters B and D."

	<sampleInstance>
	| graph members |
	graph := LmGraph instanceNestedClusters.
	members := #( #a #c #d #e ) collect: [ :each | graph nodeFor: each ].
	^ self container: graph clusters: (graph layout clusteredContainersBelow: graph) level: (LmLevel
		   nodes: members
		   extents: (members inject: IdentityDictionary new into: [ :extents :each |
			    extents at: each put: each extent.
			    extents ])
		   edges: graph edges)
]

{ #category : 'accessing' }
LmClusteredLevel >> childrenOf: aCluster [
	"Answer the members and clusters aCluster holds."

	^ aCluster children
]

{ #category : 'accessing' }
LmClusteredLevel >> clusterOf: aNode [
	"Answer the cluster directly holding aNode, a member or a cluster; nil when my container holds it."

	(clusterSet includes: aNode parent) ifFalse: [ ^ nil ].
	^ aNode parent
]

{ #category : 'accessing' }
LmClusteredLevel >> clusters [

	^ clusters
]

{ #category : 'accessing' }
LmClusteredLevel >> clustersDeepestFirst [
	"Answer my clusters, each one before its parent."

	^ clusters reversed
]

{ #category : 'accessing' }
LmClusteredLevel >> commonClusterOf: aNode and: anotherNode [
	"Answer the deepest cluster holding both nodes; nil when only my container holds both."

	| ancestors cluster |
	ancestors := IdentitySet new.
	cluster := self clusterOf: aNode.
	[ cluster isNil ] whileFalse: [
		ancestors add: cluster.
		cluster := self clusterOf: cluster ].
	cluster := self clusterOf: anotherNode.
	[ cluster isNil or: [ ancestors includes: cluster ] ] whileFalse: [ cluster := self clusterOf: cluster ].
	^ cluster
]

{ #category : 'accessing' }
LmClusteredLevel >> container [

	^ container
]

{ #category : 'testing' }
LmClusteredLevel >> isCluster: anObject [

	^ clusterSet includes: anObject
]

{ #category : 'accessing' }
LmClusteredLevel >> level [

	^ level
]

{ #category : 'initialization' }
LmClusteredLevel >> setContainer: aContainer clusters: aCollection level: aLevel [

	container := aContainer.
	clusters := aCollection asArray.
	clusterSet := clusters asIdentitySet.
	level := aLevel
]
