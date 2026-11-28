"
I choose a layout for each level from the shape of its graph, then let it place the level: a user who does not know which layout fits gets a reasonable one, and a compound graph whose parts have different shapes gets a different layout per part. My rules are those of GraphDrawing's layout picker. See `LmLayout` for what all layouts share.

## Examples

```
LmAutomaticLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleAutomatic
```

## Design Rationale

- **The first matching rule wins** (`choiceFor:`), cheapest tests first:
	1. fewer than 3 nodes, or no edge: `#grid` (`LmGridLayout`);
	2. 1000 nodes or more: `#force` (`LmForceLayout`), the only layout here that scales;
	3. a ring, every node joined to two others in one component: `#circle` (`LmCircleLayout`);
	4. a node joined to at least nine tenths of the others: `#centeredCircle` (`LmCenteredCircleLayout`);
	5. a forest, no cycle when edges are taken both ways: `#balloonTree` (`LmBalloonTreeLayout`) when four fifths of the nodes are leaves, `#tree` (`LmTreeLayout`) otherwise;
	6. at most a quarter of the edges going back in a depth-first walk: `#layered` (`LmSugiyamaLayout`);
	7. otherwise `#stress` (`LmStressLayout`, GraphDrawing's Kamada-Kawai) up to 300 nodes, `#force` beyond.
- **A choice per level.** I decide in `place:`, from the level I am given, so the same instance shared by many containers (layout inheritance) picks for each one: in `exampleAutomatic`, the boxes are in a grid since they have no edge between them, and each box gets the layout of its shape.
- **Chosen layouts have their default parameters** (`layoutNamed:`); a user who wants other parameters gives that layout directly. I have no parameter of my own.
- Edge directions count only for rule 6.

## Usage

1. Users create me (`LmAutomaticLayout new`) and give me to a container with `LmNodeContainer>>layout:`.
2. `choiceFor:` answers the name of my choice for a level, `layoutFor:` the layout itself; tools and tests read them.
3. I keep no state between two calls of `place:`; the chosen layout is made for each call and thrown away.

## Implementation Notes

The degrees (number of distinct neighbors, edges taken both ways) are computed once and shared by the rules; a forest is recognized by its edge count, one less than its nodes per component (`isForest:degrees:`); back edges are those `LmDepthFirstCycleRemover` reverses (`backEdgeCountOf:`). The cost is linear in the nodes and edges, then the cost of the chosen layout.
"
Class {
	#name : 'LmAutomaticLayout',
	#superclass : 'LmLayout',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmAutomaticLayout class >> description [

	^ 'Chooses a layout from the shape of the graph (GraphDrawing''s layout picker): a grid when there are no edges, a circle for a ring, a circle around a node joined to almost all the others, a balloon or ordinary tree for a forest, layers when few edges go backward, and otherwise stress, or force for large graphs.'
]

{ #category : 'describing' }
LmAutomaticLayout class >> layoutName [

	^ 'Automatic'
]

{ #category : 'samples' }
LmAutomaticLayout class >> sampleSmall [
	"Answer six small graphs of different shapes (shapeGraphEdges), each in a node of its own: the top level has no edge and gets a grid, and each shape gets the layout chosen for it. The model of a node is its shape and number, as 'ring/3'."

	| graph shapes modelOf |
	modelOf := [ :shape :number |
		           '{1}/{2}' format: {
			           shape.
			           number } ].
	shapes := self shapeGraphEdges asOrderedDictionary.
	graph := LmGraph new.
	graph nodes: shapes keys extent: [ :each | 12 @ 12 ] children: [ :each |
		((shapes at: each ifAbsent: [ #(  ) ])
			 flatCollect: [ :pair | pair collect: [ :number | modelOf value: each value: number ] ]
			 as: OrderedCollection) removeDuplicates ].
	shapes keysAndValuesDo: [ :shape :pairs |
		(graph nodeFor: shape) padding: 20.
		pairs do: [ :pair |
			graph addEdgeFromModel: (modelOf value: shape value: pair first) toModel: (modelOf value: shape value: pair last) ] ].
	^ self sampleOn: graph
]

{ #category : 'private - demo' }
LmAutomaticLayout class >> shapeGraphEdges [
	"Answer, for six small graphs of different shapes, the name of the shape associated with its edges (pairs of numbers): a ring, a hub, a bushy tree (two joined nodes with four leaves each), a chain, an acyclic graph and a cyclic graph. Each gets a different automatic choice."

	| cyclic |
	cyclic := OrderedCollection new.
	1 to: 8 do: [ :each |
		#( 1 3 ) do: [ :step |
			| other |
			other := each + step - 1 \\ 8 + 1.
			cyclic
				add: {
					each.
					other };
				add: {
					other.
					each } ] ].
	^ {
		  ('ring' -> ((1 to: 6) collect: [ :each |
			    {
				    each.
				    (each \\ 6 + 1) } ])).
		  ('hub' -> (((2 to: 7) collect: [ :each |
			     {
				     1.
				     each } ]) , ((2 to: 6) collect: [ :each |
				     {
					     each.
					     (each + 1) } ]))).
		  ('bushy tree' -> (#( #( 1 2 ) ) , ((3 to: 6) collect: [ :each |
			     {
				     1.
				     each } ]) , ((7 to: 10) collect: [ :each |
				     {
					     2.
					     each } ]))).
		  ('chain' -> ((1 to: 4) collect: [ :each |
			    {
				    each.
				    (each + 1) } ])).
		  ('acyclic' -> #( #( 1 2 ) #( 1 3 ) #( 2 4 ) #( 3 4 ) #( 4 5 ) #( 2 5 ) #( 5 6 ) #( 3 6 ) )).
		  ('cyclic' -> cyclic asArray) }
]

{ #category : 'private' }
LmAutomaticLayout >> backEdgeCountOf: aLevel [
	"Answer the number of connections of aLevel that go back to a node being visited in a depth-first walk: the edges a layered layout reverses."

	^ (LmDepthFirstCycleRemover new acyclicConnectionsOf: aLevel) associations count: [ :each | each key ~= each value ]
]

{ #category : 'choosing' }
LmAutomaticLayout >> choiceFor: aLevel [
	"Answer the name of the kind of layout I choose for aLevel, from its shape, with the rules of GraphDrawing's layout picker, first match wins (see layoutNamed: for the layouts): few nodes or no edge, many nodes, a ring, a hub joined to nine tenths of the other nodes at least, then the structure of the edges (choiceForEdgesOf:degrees:)."

	| size others degrees |
	size := aLevel size.
	others := size - 1.
	degrees := aLevel nodes collect: [ :each | (aLevel neighborsOf: each) size ].
	(size < 3 or: [ degrees allSatisfy: [ :each | each = 0 ] ]) ifTrue: [ ^ #grid ].
	size >= 1000 ifTrue: [ ^ #force ].
	(self isRing: aLevel degrees: degrees) ifTrue: [ ^ #circle ].
	(degrees anySatisfy: [ :each | each >= (others * 0.9) ]) ifTrue: [ ^ #centeredCircle ].
	^ self choiceForEdgesOf: aLevel degrees: degrees
]

{ #category : 'private' }
LmAutomaticLayout >> choiceForEdgesOf: aLevel degrees: aCollection [
	"Answer the choice for aLevel from the structure of its edges: a forest is a balloon tree when most nodes are leaves, a tree otherwise; a graph with few edges going backward is layered; other graphs get stress, or force when large."

	(self isForest: aLevel degrees: aCollection) ifTrue: [
		^ (aCollection count: [ :each | each <= 1 ]) >= (aLevel size * 0.8)
			  ifTrue: [ #balloonTree ]
			  ifFalse: [ #tree ] ].
	(self backEdgeCountOf: aLevel) <= (aLevel connections size * 0.25) ifTrue: [ ^ #layered ].
	^ aLevel size <= 300
		  ifTrue: [ #stress ]
		  ifFalse: [ #force ]
]

{ #category : 'private' }
LmAutomaticLayout >> isForest: aLevel degrees: aCollection [
	"Answer whether aLevel has no cycle when edges are taken in both directions: each component of k nodes has k - 1 edges."

	| undirectedEdges |
	undirectedEdges := (aCollection inject: 0 into: [ :sum :each | sum + each ]) / 2.
	^ undirectedEdges = (aLevel size - aLevel components size)
]

{ #category : 'private' }
LmAutomaticLayout >> isRing: aLevel degrees: aCollection [
	"Answer whether aLevel is a single cycle: connected, every node joined to exactly two others."

	^ (aCollection allSatisfy: [ :each | each = 2 ]) and: [ aLevel components size = 1 ]
]

{ #category : 'choosing' }
LmAutomaticLayout >> layoutFor: aLevel [
	"Answer the layout I choose for aLevel."

	^ self layoutNamed: (self choiceFor: aLevel)
]

{ #category : 'choosing' }
LmAutomaticLayout >> layoutNamed: aSymbol [
	"Answer a new layout of the kind aSymbol names, with its default parameters."

	aSymbol = #grid ifTrue: [ ^ LmGridLayout new ].
	aSymbol = #circle ifTrue: [ ^ LmCircleLayout new ].
	aSymbol = #centeredCircle ifTrue: [ ^ LmCenteredCircleLayout new ].
	aSymbol = #balloonTree ifTrue: [ ^ LmBalloonTreeLayout new ].
	aSymbol = #tree ifTrue: [ ^ LmTreeLayout new ].
	aSymbol = #layered ifTrue: [ ^ LmSugiyamaLayout new ].
	aSymbol = #stress ifTrue: [ ^ LmStressLayout new ].
	aSymbol = #force ifTrue: [ ^ LmForceLayout new ].
	^ self error: 'No layout named ' , aSymbol
]

{ #category : 'placing' }
LmAutomaticLayout >> place: aLevel [
	"Place aLevel with the layout I choose for its shape."

	^ (self layoutFor: aLevel) place: aLevel
]
