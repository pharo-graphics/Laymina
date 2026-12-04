"
I choose a layout for each level from the shape of its graph, then let it place the level: a user who does not know which layout fits gets a reasonable one, and a compound graph whose parts have different shapes gets a different layout per part. I choose the best bid of my `LmLayoutAdvisor`. See `LmLayout` for what all layouts share.

```
   level with a tree      -> asks LmLayoutAdvisor -> LmTreeLayout
   level with a cycle     -> asks LmLayoutAdvisor -> LmSugiyamaLayout
   level with no edge     -> asks LmLayoutAdvisor -> LmGridLayout
   each level of a compound graph gets its own choice
```

## Examples

```
LmAutomaticLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleAutomatic
```

## Design Rationale

- **The knowledge is in the selectors.** I used to hold GraphDrawing's layout picker as a chain of rules, first match wins. Each rule is now the fit of the bid of a subclass of `LmLayoutSelector` (see its comment), and the rules that came first fit better, so my choices did not change: few nodes or no edge, a grid; 1000 nodes or more, force; a ring, a circle; a hub, a centered circle; a forest, a balloon tree or a tree; few edges going back, layered; otherwise stress, or force beyond 300 nodes.
- **A choice per level.** I decide in `place:`, from the level I am given, so the same instance shared by many containers (layout inheritance) picks for each one: in `exampleAutomatic`, the boxes are in a grid since they have no edge between them, and each box gets the layout of its shape.
- **The advisor can be replaced** (`advisor:`), to restrict the layouts I choose among or to add selectors; by default it asks every selector and ranks their bids by fit; an advisor ranking by fit and speed (`LmBidRanking byFitAndSpeed`) makes me choose cheaper layouts on large graphs.
- **Chosen layouts are configured by their selector**, with default parameters today; a user who wants other parameters gives that layout directly.

## Usage

1. Users create me (`LmAutomaticLayout new`) and give me to a container with `LmNodeContainer>>layout:`.
2. `choiceFor:` answers the kind of my choice for a level (`#grid`, `#layered`, ...), `layoutFor:` the layout itself; tools and tests read them. `LmLayoutAdvisor>>basketFor:` gives the other bids, with their facts and reasons.
3. I keep no state between two calls of `place:`; the chosen layout is made for each call and thrown away.

## Implementation Notes

Choosing costs one `LmGraphProfile` of the level (linear passes, a depth-first walk and a longest-path layering), then the cost of the chosen layout.
"
Class {
	#name : 'LmAutomaticLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'advisor'
	],
	#category : 'Laymina-Advisor-Layouts',
	#package : 'Laymina-Advisor',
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

{ #category : 'private - samples' }
LmAutomaticLayout class >> modelOf: aShape number: aNumber [
	"Answer the model of the node aNumber of the shape aShape, as 'ring/3'."

	^ '{1}/{2}' format: {
		  aShape.
		  aNumber }
]

{ #category : 'private - samples' }
LmAutomaticLayout class >> modelsOf: aShapeAssociation [
	"Answer the models of the nodes of a shape (name -> pairs of numbers), each once, in the order they come."

	| models |
	models := OrderedCollection new.
	aShapeAssociation value do: [ :pair |
		pair do: [ :number |
			| model |
			model := self modelOf: aShapeAssociation key number: number.
			(models includes: model) ifFalse: [ models add: model ] ] ].
	^ models asArray
]

{ #category : 'samples' }
LmAutomaticLayout class >> samplePackages [
	<layoutSample>
	^ self packagesSample
]

{ #category : 'samples' }
LmAutomaticLayout class >> sampleRing [
	<layoutSample>
	^ self ringSample
]

{ #category : 'samples' }
LmAutomaticLayout class >> sampleShapes [
	"Six small graphs of different shapes (shapeGraphEdges), each in a box of its own: the top level has no edge, and each shape gets the layout chosen for it. The model of a node is its shape and number, as 'ring/3'."

	<layoutSample>
	| shapes |
	shapes := self shapeGraphEdges.
	^ self newSample
		  name: 'Six shapes';
		  description: 'Six small graphs of different shapes, each in a box: each box gets the layout chosen for its shape.';
		  nodes: (shapes collect: [ :each | each key ]);
		  boxes: (shapes collect: [ :each | each key -> (self modelsOf: each) ]);
		  edges:
			  (shapes flatCollect: [ :each |
				   each value collect: [ :pair | pair collect: [ :number | self modelOf: each key number: number ] ] ]);
		  nodeExtent: 12 @ 12;
		  yourself
]

{ #category : 'samples' }
LmAutomaticLayout class >> sampleSmallTree [

	<layoutSample>
	^ self smallTreeSample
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

{ #category : 'accessing' }
LmAutomaticLayout >> advisor [

	^ advisor
]

{ #category : 'accessing' }
LmAutomaticLayout >> advisor: anAdvisor [

	advisor := anAdvisor
]

{ #category : 'choosing' }
LmAutomaticLayout >> choiceFor: aLevel [
	"Answer the name of the kind of layout I choose for aLevel: the kind of the best bid of my advisor."

	^ (advisor bestBidFor: aLevel) name
]

{ #category : 'initialization' }
LmAutomaticLayout >> initialize [

	super initialize.
	advisor := LmLayoutAdvisor new
]

{ #category : 'choosing' }
LmAutomaticLayout >> layoutFor: aLevel [
	"Answer the layout I choose for aLevel: the one of the best bid of my advisor."

	^ (advisor bestBidFor: aLevel) layout
]

{ #category : 'placing' }
LmAutomaticLayout >> place: aLevel [
	"Place aLevel with the layout I choose for its shape."

	^ (self layoutFor: aLevel) place: aLevel
]
