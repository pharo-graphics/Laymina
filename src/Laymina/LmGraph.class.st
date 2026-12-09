"
I am a Laymina graph: nodes wrapping domain models, nodes nested in nodes, and directed edges between any two of them. I am the input of a layout computation and I am never changed by it: `computeLayout` answers a separate `LmLayoutResult`.

I index my nodes by model, so `nodeFor: aModel` finds a node, and I build graphs from domain collections with `nodes:extent:`, `nodes:extent:children:`, `edgesFrom:` and `edgesToAll:`. I also hold the layout of my top-level nodes (`layout:`, a grid by default) and the router of all my edges (`router:`, straight by default).

```
   LmGraph (layout of the top level, router)
     +-- node a (model #a)
     +-- node B (layout, padding)          edges: a -> c, c -> d
     |     +-- node c                      (any two nodes, any depth)
     |     +-- node d
   computeLayout --> LmLayoutResult (I stay unchanged)
```

## Examples

```
LmGraph exampleCollectionHierarchyLayout.
LmGraph exampleNestedPackagesLayout
```

## Design Rationale

- I am the only creator of nodes and edges, so I can check every addition once, when the graph is built: a model gets one node, a parent belongs to me, both ends of an edge belong to me. Layout algorithms therefore never validate their input.
- Models are compared with `=` by default; `LmGraph identity` compares them with `==` for models whose equality is too loose (equal strings that are different things).
- Nodes and edges keep insertion order (ordered collections, never sets), which makes every layout deterministic.
- The builder messages take blocks or selectors, mirroring what Roassal users did with `RSLineBuilder`, without any graphics.

## Usage

1. A user creates me with `new` or `identity`, then adds nodes and edges, with the building messages or with `addNode:extent:in:` and `addEdgeFrom:to:`.
2. The user tunes layouts per container and my router.
3. `computeLayout` hands me to `LmLayoutEngine`, which reads me and answers an `LmLayoutResult`; I can be laid out again after changes.
4. `LmBlocGraphBuilder` holds one of me and fills it from its own building messages.

I am mutable while being built and not meant to be changed during a layout computation.

## Invariants and Assumptions

- Each model has at most one node.
- `nodes` lists every node at every depth; `children` only the top-level ones.
- Once a node has been added, the model comparison (`beIdentity`) cannot change.
"
Class {
	#name : 'LmGraph',
	#superclass : 'LmNodeContainer',
	#instVars : [
		'nodesByModel',
		'edges',
		'router',
		'allNodes'
	],
	#category : 'Laymina-Graph',
	#package : 'Laymina',
	#tag : 'Graph'
}

{ #category : 'examples' }
LmGraph class >> exampleCollectionHierarchyLayout [
	"Inspect the layout result of a small class hierarchy: node bounds and edge routes."

	<example>
	^ self instanceCollectionHierarchy computeLayout inspect
]

{ #category : 'examples' }
LmGraph class >> exampleNestedPackagesLayout [
	"Inspect the layout result of packages holding classes: child bounds are relative to their package."

	<example>
	^ self instanceNestedPackages computeLayout inspect
]

{ #category : 'instance creation' }
LmGraph class >> identity [
	"Answer a graph that compares node models by identity."

	^ self new
		  beIdentity;
		  yourself
]

{ #category : 'instances' }
LmGraph class >> instanceCollectionHierarchy [
	"A tree of ten collection classes, each node 80 @ 20, with an edge from each class to its subclasses, laid out as a tree."

	<sampleInstance>
	| graph |
	graph := self new.
	graph layout: LmTreeLayout new.
	graph
		nodes: {
			Collection.
			SequenceableCollection.
			HashedCollection.
			OrderedCollection.
			ArrayedCollection.
			Array.
			String.
			Set.
			Dictionary.
			IdentityDictionary }
		extent: [ :each | 80 @ 20 ].
	graph edgesFrom: #superclass.
	^ graph
]

{ #category : 'instances' }
LmGraph class >> instanceIdentityStrings [
	"Two nodes for two equal strings: an identity graph keeps them apart."

	<sampleInstance>
	| graph |
	graph := self identity.
	graph addNode: 'twin' copy extent: 40 @ 20.
	graph addNode: 'twin' copy extent: 40 @ 20.
	^ graph
]

{ #category : 'instances' }
LmGraph class >> instanceNestedClusters [
	"A node a above a box B holding c and a box D (d and e), laid out in layers with clusters on: the edges into B and D place their nodes in the layers below a."

	<sampleInstance>
	| graph b d |
	graph := self new.
	graph layout: (LmSugiyamaLayout new
		 clusters: true;
		 yourself).
	graph router: LmPolylineRouter new.
	graph addNode: #a extent: 30 @ 20.
	b := graph addNode: #B extent: 0 @ 0.
	b padding: 10.
	graph addNode: #c extent: 30 @ 20 in: b.
	d := graph addNode: #D extent: 0 @ 0 in: b.
	d padding: 10.
	graph addNode: #d extent: 30 @ 20 in: d.
	graph addNode: #e extent: 30 @ 20 in: d.
	#( #( #a #c ) #( #a #d ) #( #c #e ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'instances' }
LmGraph class >> instanceNestedPackages [
	"Two packages holding classes: packages in a row, classes in a vertical line inside each package, an edge between classes of different packages."

	<sampleInstance>
	| graph |
	graph := self new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 30;
		 alignment: #start;
		 yourself).
	graph nodes: #( 'Kernel' 'Collections' ) extent: [ :each | 60 @ 20 ] children: [ :each |
		each = 'Kernel'
			ifTrue: [ #( #Object #Boolean ) ]
			ifFalse: [
				each = 'Collections'
					ifTrue: [ #( #Array #Set #Bag ) ]
					ifFalse: [ #(  ) ] ] ].
	(graph nodeFor: 'Kernel') layout: LmVerticalLineLayout new.
	(graph nodeFor: 'Collections') layout: LmVerticalLineLayout new.
	graph addEdgeFromModel: #Object toModel: #Array.
	^ graph
]

{ #category : 'adding' }
LmGraph >> addEdgeFrom: aNode to: anotherNode [
	"Add a directed edge between two of my nodes and answer it."

	^ self addEdgeFrom: aNode to: anotherNode model: aNode model -> anotherNode model
]

{ #category : 'adding' }
LmGraph >> addEdgeFrom: aNode to: anotherNode model: anObject [
	"Add a directed edge between two of my nodes, representing anObject, and answer it."

	| edge |
	((self includesNode: aNode) and: [ self includesNode: anotherNode ]) ifFalse: [
		LmInvalidGraphError signal: 'Both ends of an edge must belong to this graph' ].
	edge := LmEdge source: aNode target: anotherNode model: anObject.
	edges add: edge.
	^ edge
]

{ #category : 'adding' }
LmGraph >> addEdgeFromModel: aModel toModel: anotherModel [

	^ self addEdgeFrom: (self nodeFor: aModel) to: (self nodeFor: anotherModel)
]

{ #category : 'adding' }
LmGraph >> addNode: aModel extent: aPoint [
	"Add a top-level node for aModel and answer it."

	^ self addNode: aModel extent: aPoint in: self
]

{ #category : 'adding' }
LmGraph >> addNode: aModel extent: aPoint in: aContainer [
	"Add a node for aModel as a child of aContainer (me or one of my nodes) and answer it. aPoint is the extent of a leaf, or the minimum extent once the node has children."

	| node |
	(self includesModel: aModel) ifTrue: [ LmInvalidGraphError signal: 'Duplicate model ' , aModel printString ].
	(aContainer == self or: [ self includesNode: aContainer ]) ifFalse: [
		LmInvalidGraphError signal: 'The parent does not belong to this graph' ].
	node := LmNode model: aModel extent: aPoint parent: aContainer.
	aContainer addChild: node.
	nodesByModel at: aModel put: node.
	allNodes add: node.
	^ node
]

{ #category : 'private' }
LmGraph >> addNodeTree: aModel extent: aBlock children: aChildrenBlock in: aContainer [

	| node |
	node := self addNode: aModel extent: (aBlock value: aModel) in: aContainer.
	(aChildrenBlock value: aModel) do: [ :each |
		self
			addNodeTree: each
			extent: aBlock
			children: aChildrenBlock
			in: node ]
]

{ #category : 'initialization' }
LmGraph >> beIdentity [
	"Compare node models by identity instead of equality."

	allNodes ifNotEmpty: [ LmInvalidGraphError signal: 'The model comparison must be chosen before adding nodes' ].
	nodesByModel := IdentityDictionary new
]

{ #category : 'collapsing' }
LmGraph >> collapsing: aCollectionOfModels [
	"Answer a new graph showing me with the nodes of aCollectionOfModels collapsed: each is a leaf of its own extent, its descendants are left out, and the edges to or from them go to it instead, one edge per pair of ends however many they stand for (its model the Array of their models, its weight the sum of theirs); edges inside a collapsed node are left out. Edges between nodes still shown are kept as they are. I am not changed, so collapsing other models or none (expanding) starts again from me, and results stay values. A model that is not a compound node of mine is ignored; a node collapsed inside another collapsed node is hidden with it."

	| copy shown |
	copy := self class new.
	nodesByModel class == IdentityDictionary ifTrue: [ copy beIdentity ].
	copy
		layout: layout;
		padding: padding;
		router: router.
	shown := IdentityDictionary new.
	self
		copyChildrenOf: self
		into: copy
		in: copy
		collapsing: aCollectionOfModels asSet
		shown: shown.
	self copyEdgesInto: copy shown: shown.
	^ copy
]

{ #category : 'computing' }
LmGraph >> computeLayout [
	"Lay out my nodes and route my edges; answer an LmLayoutResult. I am left unchanged."

	^ LmLayoutEngine new computeLayoutOf: self
]

{ #category : 'computing' }
LmGraph >> computeLayoutFrom: aResult [
	"Lay out my nodes and route my edges as computeLayout does, keeping the nodes I share with the graph of aResult (same model, same parent model) close to where aResult put them, as far as each layout can; answer a new LmLayoutResult. aResult nil lays out from scratch."

	^ LmLayoutEngine new computeLayoutOf: self from: aResult
]

{ #category : 'collapsing' }
LmGraph >> copyChildrenOf: aContainer into: aGraph in: aCopiedContainer collapsing: aSet shown: aDictionary [
	"Copy the children of aContainer into aCopiedContainer of aGraph, recursively, stopping at the nodes of collapsed models; note in aDictionary, for each of my nodes, the node of aGraph that shows it: its copy, or the copy of its collapsed ancestor."

	aContainer children do: [ :each |
		| copy |
		copy := aGraph addNode: each model extent: each extent in: aCopiedContainer.
		copy
			layout: each layout;
			padding: each padding.
		aDictionary at: each put: copy.
		(aSet includes: each model)
			ifTrue: [ each allChildrenDo: [ :hidden | aDictionary at: hidden put: copy ] ]
			ifFalse: [
				self
					copyChildrenOf: each
					into: aGraph
					in: copy
					collapsing: aSet
					shown: aDictionary ] ]
]

{ #category : 'collapsing' }
LmGraph >> copyEdgesInto: aGraph shown: aDictionary [
	"Copy my edges into aGraph, between the nodes that show their ends (aDictionary): as they are when both ends are shown themselves, otherwise merged into one edge per pair of shown ends, left out when both ends are shown by the same node."

	| merged |
	merged := OrderedDictionary new.
	edges do: [ :each |
		| source target |
		source := aDictionary at: each source.
		target := aDictionary at: each target.
		(source model = each source model and: [ target model = each target model ])
			ifTrue: [
				(aGraph addEdgeFrom: source to: target model: each model)
					weight: each weight;
					minimumLength: each minimumLength;
					labelExtent: each labelExtent;
					headContainer: (each headContainer ifNotNil: [ :container | self shownContainer: container in: aGraph ]);
					tailContainer: (each tailContainer ifNotNil: [ :container | self shownContainer: container in: aGraph ]) ]
			ifFalse: [
				source == target ifFalse: [
					(merged
						 at: {
							 source.
							 target }
						 ifAbsentPut: [ OrderedCollection new ]) add: each ] ] ].
	merged keysAndValuesDo: [ :ends :group |
		(aGraph addEdgeFrom: ends first to: ends second model: (group collect: [ :each | each model ] as: Array)) weight:
			(group inject: 0 into: [ :sum :each | sum + each weight ]) ]
]

{ #category : 'accessing' }
LmGraph >> edges [

	^ edges
]

{ #category : 'building' }
LmGraph >> edgesFrom: aBlock [
	"For each node, add an edge from the node of the model answered by aBlock (a block or a selector) to it. Models answered by aBlock that have no node are skipped."

	allNodes copy do: [ :each |
		| sourceModel |
		sourceModel := aBlock value: each model.
		(self includesModel: sourceModel) ifTrue: [ self addEdgeFrom: (self nodeFor: sourceModel) to: each ] ]
]

{ #category : 'building' }
LmGraph >> edgesToAll: aBlock [
	"For each node, add an edge from it to the node of each model answered by aBlock (a block or a selector answering a collection). Models without a node are skipped."

	allNodes copy do: [ :each |
		(aBlock value: each model) do: [ :targetModel |
			(self includesModel: targetModel) ifTrue: [ self addEdgeFrom: each to: (self nodeFor: targetModel) ] ] ]
]

{ #category : 'accessing' }
LmGraph >> graph [

	^ self
]

{ #category : 'accessing' }
LmGraph >> includesModel: aModel [

	^ nodesByModel includesKey: aModel
]

{ #category : 'accessing' }
LmGraph >> includesNode: aNode [

	^ (nodesByModel at: aNode model ifAbsent: [ ^ false ]) == aNode
]

{ #category : 'initialization' }
LmGraph >> initialize [

	super initialize.
	nodesByModel := Dictionary new.
	allNodes := OrderedCollection new.
	edges := OrderedCollection new.
	layout := LmGridLayout new.
	router := LmStraightRouter new.
	padding := 0
]

{ #category : 'accessing' }
LmGraph >> isGraph [

	^ true
]

{ #category : 'accessing' }
LmGraph >> nodeFor: aModel [

	^ nodesByModel at: aModel ifAbsent: [ LmInvalidGraphError signal: 'No node for ' , aModel printString ]
]

{ #category : 'accessing' }
LmGraph >> nodeFor: aModel ifAbsent: aBlock [

	^ nodesByModel at: aModel ifAbsent: aBlock
]

{ #category : 'accessing' }
LmGraph >> nodes [
	"Answer all my nodes, at every depth, in insertion order."

	^ allNodes
]

{ #category : 'building' }
LmGraph >> nodes: aCollection extent: aBlock [
	"Add a top-level leaf node for each model of aCollection; aBlock answers the extent of a model."

	aCollection do: [ :each | self addNode: each extent: (aBlock value: each) ]
]

{ #category : 'building' }
LmGraph >> nodes: aCollection extent: aBlock children: aChildrenBlock [
	"Add a top-level node for each model of aCollection, and below each node the nodes of the models answered by aChildrenBlock, recursively. aBlock answers the extent of a model (the minimum extent when it has children)."

	aCollection do: [ :each |
		self
			addNodeTree: each
			extent: aBlock
			children: aChildrenBlock
			in: self ]
]

{ #category : 'accessing' }
LmGraph >> parent [

	^ self shouldNotImplement
]

{ #category : 'accessing' }
LmGraph >> router [

	^ router
]

{ #category : 'accessing' }
LmGraph >> router: aRouter [

	router := aRouter
]

{ #category : 'collapsing' }
LmGraph >> shownContainer: aContainer in: aGraph [
	"Answer the node of aGraph standing for aContainer, one of my nodes or me, or nil when it is hidden."

	aContainer isGraph ifTrue: [ ^ aGraph ].
	^ aGraph nodeFor: aContainer model ifAbsent: [ nil ]
]
