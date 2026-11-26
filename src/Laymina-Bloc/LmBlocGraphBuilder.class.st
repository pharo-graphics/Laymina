"
I show a Laymina graph with Bloc: I create an element per node and per edge, measure the leaf elements to size their nodes, lay the graph out and move the elements where the result says. Elements of children are nested in the element of their compound node, and each edge element lives in the element of the deepest container holding both ends, so it moves with it.

I fill my `LmGraph` from domain models (`nodes:`, `nodes:children:`, `edgesFrom:`, `edgesToAll:`); shapes are blocks (`nodeShape:`, `compoundShape:`, `edgeShape:`) with plain defaults.

## Examples

```
LmBlocGraphBuilder exampleCollectionHierarchy.
LmBlocGraphBuilder exampleNestedPackages.
LmBlocGraphBuilder exampleSugiyama.
LmBlocGraphBuilder exampleForce.
LmBlocGraphBuilder exampleCircle.
LmBlocGraphBuilder exampleAllCollectionClasses.
LmBlocGraphBuilder exampleBlocPackageDependencies.
LmBlocGraphBuilder exampleBlocClassReferences.
LmBlocGraphBuilder exampleLayminaByTag
```

## Design Rationale

- Layout happens once, when asked (`build`, `relayout`), and not during each Bloc layout pass: visualization layouts are expensive and should not move nodes when a window is resized. Elements are therefore placed in containers using `BlBasicLayout`.
- The Laymina graph stays free of Bloc: I am the only place where the two meet.
- Edges are elements with a `BlPolylineGeometry` whose vertices are relative to the element, positioned at the bounds of the route.

## Usage

1. A user creates me, adds models and edges, chooses layouts (`layout:`, or on nodes of `graph`) and shapes.
2. `build` answers the container element, to add to a space or another element.
3. After changing layouts or element contents, `relayout` measures and places everything again; nothing is animated in v1.
4. `elementFor:`, `edgeElementFor:` and `result` give access to what I built.

## Implementation Notes

- Positions are applied by the next Bloc layout pass of the container (its space, or `forceLayout` in tests).
- `measure:` sends `forceLayout` to each detached leaf element: Bloc's `measure:` with an unspecified extent answers 0 @ 0 for an element sized with `extent:`.
"
Class {
	#name : 'LmBlocGraphBuilder',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'nodeShape',
		'compoundShape',
		'edgeShape',
		'nodeElements',
		'edgeElements',
		'container',
		'result'
	],
	#category : 'Laymina-Bloc',
	#package : 'Laymina-Bloc'
}

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> classesReferencingEachOtherIn: aPackage [
	"Answer the classes of aPackage that reference, or are referenced by, another class of aPackage, sorted by name."

	| classes referenced |
	classes := aPackage definedClasses asSortedCollection: [ :a :b | a name <= b name ].
	referenced := IdentitySet new.
	classes do: [ :each | referenced addAll: ((self referencedClassesOf: each) select: [ :other | other package == aPackage ]) ].
	^ classes select: [ :each |
		  (referenced includes: each) or: [ (self referencedClassesOf: each) anySatisfy: [ :other | other package == aPackage ] ] ]
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleAllCollectionClasses [
	"Every collection class of the image as a tree."

	<example>
	^ self open: self instanceAllCollectionClasses titled: 'Laymina: all collection classes'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleBlocClassReferences [
	"Hundreds of Bloc classes and their references, laid out by forces."

	<example>
	^ self open: self instanceBlocClassReferences titled: 'Laymina: Bloc class references'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleBlocPackageDependencies [
	"The dependencies between Bloc packages, in layers."

	<example>
	^ self open: self instanceBlocPackageDependencies titled: 'Laymina: Bloc package dependencies'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCircle [
	"A ring with chords drawn on a circle."

	<example>
	^ self open: self instanceCircle titled: 'Laymina circle'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleCollectionHierarchy [
	"A class hierarchy drawn as a tree."

	<example>
	^ self open: self instanceCollectionHierarchy titled: 'Laymina tree'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleForce [
	"A ring with chords drawn by a force simulation."

	<example>
	^ self open: self instanceForce titled: 'Laymina force'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleLayminaByTag [
	"Laymina itself: its classes grouped by package tag, with their references."

	<example>
	^ self open: self instanceLayminaByTag titled: 'Laymina: classes by tag'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleNestedPackages [
	"Packages drawn as boxes holding their classes, each package with its own layout."

	<example>
	^ self open: self instanceNestedPackages titled: 'Laymina nested'
]

{ #category : 'examples' }
LmBlocGraphBuilder class >> exampleSugiyama [
	"A dependency graph drawn in layers; the edge closing the cycle points upward."

	<example>
	^ self open: self instanceSugiyama titled: 'Laymina layered'
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceAllCollectionClasses [
	"A builder holding every collection class of the image (more than a hundred) and their superclass edges, laid out as a tree growing to the right."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmTreeLayout new
		 orientation: #leftRight;
		 horizontalGap: 4;
		 verticalGap: 40;
		 yourself).
	builder nodes: (Collection withAllSubclasses asSortedCollection: [ :a :b | a name <= b name ]).
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceBlocClassReferences [
	"A builder holding the hundreds of classes of the Bloc package that reference each other, drawn as dots (elements in orange, others in blue), laid out by forces."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmForceLayout new
		 springLength: 15;
		 charge: 60;
		 yourself).
	builder nodeShape: [ :each |
		BlElement new
			extent: 8 @ 8;
			geometry: BlCircleGeometry new;
			background: ((each includesBehavior: BlElement)
				 ifTrue: [ Color orange ]
				 ifFalse: [ Color blue ]);
			yourself ].
	builder nodes: (self classesReferencingEachOtherIn: 'Bloc' asPackage).
	builder edgesToAll: [ :each | self referencedClassesOf: each ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceBlocPackageDependencies [
	"A builder holding the Bloc packages of the image (tests, examples and demos excluded), labeled by their plain names, and an edge from each package to each package it uses, laid out in layers from left to right with bent long edges."

	<sampleInstance>
	| builder packages |
	builder := self new.
	builder layout: (LmSugiyamaLayout new
		 orientation: #leftRight;
		 layerGap: 80;
		 nodeGap: 8;
		 yourself).
	builder router: LmPolylineRouter new.
	builder nodeShape: [ :each | builder nodeElementLabeled: each asString ].
	packages := PackageOrganizer default packages select: [ :each |
		            (each name beginsWith: 'Bloc') and: [
			            #( 'Test' 'Example' 'Demo' ) noneSatisfy: [ :word | each name includesSubstring: word ] ] ].
	builder nodes: (packages collect: [ :each | each name ]) asSortedCollection.
	builder edgesToAll: [ :each | self packageNamesUsedBy: each asPackage ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCircle [
	"The ring of twelve numbers on a circle."

	<sampleInstance>
	^ self instanceForce
		  layout: LmCircleLayout new;
		  yourself
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceCollectionHierarchy [
	"A builder holding ten collection classes and their superclass edges, laid out as a tree; it is not built yet."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmTreeLayout new
		 horizontalGap: 10;
		 verticalGap: 30;
		 yourself).
	builder nodes: {
		Collection.
		SequenceableCollection.
		HashedCollection.
		OrderedCollection.
		ArrayedCollection.
		Array.
		String.
		Set.
		Dictionary.
		IdentityDictionary }.
	builder edgesFrom: #superclass.
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceForce [
	"A builder holding a ring of twelve numbers with a few chords, laid out by forces."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: LmForceLayout new.
	builder nodes: (1 to: 12).
	1 to: 12 do: [ :each | builder graph addEdgeFromModel: each toModel: each \\ 12 + 1 ].
	#( #( 1 7 ) #( 3 9 ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceLayminaByTag [
	"A builder holding the classes of Laymina nested in a box per package tag, labeled by the plain tag name, each box laid out in layers, with an edge from each class to each Laymina class it references."

	<sampleInstance>
	| builder package |
	builder := self new.
	package := 'Laymina' asPackage.
	builder layout: (LmFlowLayout new
		 gap: 30;
		 maximumWidth: 1400;
		 yourself).
	builder router: LmPolylineRouter new.
	builder compoundShape: [ :each | builder compoundElementLabeled: each asString ].
	builder nodes: package tagNames asSortedCollection children: [ :each |
		each isString
			ifTrue: [ (package tagNamed: each) classes asSortedCollection: [ :a :b | a name <= b name ] ]
			ifFalse: [ #(  ) ] ].
	package tagNames do: [ :each |
		(builder graph nodeFor: each)
			padding: 20;
			layout: (LmSugiyamaLayout new
				 layerGap: 30;
				 nodeGap: 10;
				 yourself) ].
	builder edgesToAll: [ :each |
		each isString
			ifTrue: [ #(  ) ]
			ifFalse: [ self referencedClassesOf: each ] ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceNestedPackages [
	"A builder holding two packages and their classes; the first package is laid out in layers, the second as a column, with an edge across packages."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: (LmHorizontalLineLayout new
		 gap: 30;
		 alignment: #start;
		 yourself).
	builder router: LmPolylineRouter new.
	builder nodes: #( 'Graph' 'Bloc' ) children: [ :each |
		each = 'Graph'
			ifTrue: [ #( #LmGraph #LmNode #LmEdge #LmLevel ) ]
			ifFalse: [
				each = 'Bloc'
					ifTrue: [ #( #LmBlocGraphBuilder #BlElement ) ]
					ifFalse: [ #(  ) ] ] ].
	(builder graph nodeFor: 'Graph') layout: (LmSugiyamaLayout new
		 layerGap: 25;
		 nodeGap: 10;
		 yourself).
	(builder graph nodeFor: 'Bloc') layout: LmVerticalLineLayout new.
	#( 'Graph' 'Bloc' ) do: [ :each | (builder graph nodeFor: each) padding: 20 ].
	#( #( #LmGraph #LmNode ) #( #LmGraph #LmEdge ) #( #LmNode #LmLevel ) #( #LmEdge #LmLevel ) #( #LmGraph #LmLevel )
	   #( #LmBlocGraphBuilder #LmGraph ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'instances' }
LmBlocGraphBuilder class >> instanceSugiyama [
	"A builder holding a small dependency graph with a cycle, laid out in layers with bent edges."

	<sampleInstance>
	| builder |
	builder := self new.
	builder layout: LmSugiyamaLayout new.
	builder router: LmPolylineRouter new.
	builder nodes: #( #parse #check #compile #link #run #debug ).
	#( #( #parse #check ) #( #check #compile ) #( #parse #compile ) #( #compile #link ) #( #link #run ) #( #run #debug )
	   #( #debug #compile ) #( #check #run ) ) do: [ :each | builder graph addEdgeFromModel: each first toModel: each last ].
	^ builder
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> open: aBuilder titled: aString [
	"Build aBuilder on a white background with a margin and open it in a space titled aString. The space is at least 800 @ 600; a graph larger than 1400 @ 900 is scaled down to fit."

	| graphElement extent scale frame root space |
	graphElement := aBuilder build.
	extent := aBuilder result extent max: 1 @ 1.
	scale := (1400 / extent x min: 900 / extent y) min: 1.
	graphElement transformDo: [ :t |
		t origin: BlAffineTransformationTopLeftOrigin new.
		t scaleBy: scale ].
	frame := BlElement new
		         extent: extent * scale;
		         addChild: graphElement;
		         yourself.
	root := BlElement new
		        layout: BlFrameLayout new;
		        constraintsDo: [ :c |
			        c horizontal matchParent.
			        c vertical matchParent ];
		        padding: (BlInsets all: 40);
		        background: Color white;
		        addChild: frame;
		        yourself.
	space := BlSpace new.
	space title: aString.
	space extent: (frame extent + 80 max: 800 @ 600).
	space root addChild: root.
	^ space show
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> packageNamesUsedBy: aPackage [
	"Answer the names of the packages defining a class referenced by a method of aPackage, other than aPackage, sorted."

	^ (((aPackage methods flatCollect: [ :each | each referencedClasses ]) collect: [ :each | each package name ] as: Set)
		   copyWithout: aPackage name) asSortedCollection
]

{ #category : 'private - demo' }
LmBlocGraphBuilder class >> referencedClassesOf: aClass [
	"Answer the classes referenced by the methods of aClass and of its metaclass, other than aClass, sorted by name."

	^ ((aClass methods , aClass class methods flatCollect: [ :each | each referencedClasses ]) asSet reject: [ :each |
		   each == aClass ]) asSortedCollection: [ :a :b | a name <= b name ]
]

{ #category : 'building' }
LmBlocGraphBuilder >> build [
	"Create the elements of the nodes and edges, lay them out and answer the element holding them."

	container := BlElement new.
	container
		layout: BlBasicLayout new;
		clipChildren: false.
	self createElementsIn: graph parentElement: container.
	graph edges do: [ :each | edgeElements at: each put: (edgeShape value: each) ].
	self relayout.
	^ container
]

{ #category : 'shapes' }
LmBlocGraphBuilder >> compoundElementLabeled: aString [
	"Answer the default compound element, a pale box sized by the layout, with aString in small gray letters in its top-left corner. The label lies in the padding of the node: give the node a padding of about 20 so that it does not overlap the children."

	^ BlElement new
		  background: (Color gray alpha: 0.08);
		  border: (BlBorder paint: (Color gray alpha: 0.6) width: 1);
		  addChild: (BlTextElement new
			   text: (aString asRopedText
				    fontSize: 9;
				    foreground: Color darkGray;
				    yourself);
			   position: 4 @ 3;
			   yourself);
		  yourself
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> compoundShape: aBlock [
	"aBlock answers the element of a model having children; I set its extent and add the elements of the children to it."

	compoundShape := aBlock
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> container [
	"Answer the element holding the whole graph."

	^ container
]

{ #category : 'private' }
LmBlocGraphBuilder >> createElementsIn: aContainer parentElement: anElement [

	aContainer children do: [ :each |
		| element |
		element := each isLeaf
			           ifTrue: [ nodeShape value: each model ]
			           ifFalse: [ compoundShape value: each model ].
		nodeElements at: each put: element.
		anElement addChild: element.
		each isLeaf ifFalse: [
			element
				layout: BlBasicLayout new;
				clipChildren: false.
			self createElementsIn: each parentElement: element ] ]
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> defaultCompoundElementFor: aModel [
	"Answer a pale box showing the print string of aModel."

	^ self compoundElementLabeled: aModel printString
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> defaultEdgeElement [
	"Answer a thin gray line; its geometry comes from the route of its edge."

	^ BlElement new
		  background: BlTransparentBackground new;
		  border: (BlBorder paint: Color gray width: 1);
		  outskirts: BlOutskirts centered;
		  yourself
]

{ #category : 'defaults' }
LmBlocGraphBuilder >> defaultNodeElementFor: aModel [
	"Answer a light box showing the print string of aModel."

	^ self nodeElementLabeled: aModel printString
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> edgeElementFor: anEdge [

	^ edgeElements at: anEdge
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> edgeShape: aBlock [
	"aBlock answers the element of an LmEdge; I give it a polyline geometry following the route of the edge."

	edgeShape := aBlock
]

{ #category : 'building' }
LmBlocGraphBuilder >> edgesFrom: aBlock [
	"See LmGraph>>edgesFrom:."

	graph edgesFrom: aBlock
]

{ #category : 'building' }
LmBlocGraphBuilder >> edgesToAll: aBlock [
	"See LmGraph>>edgesToAll:."

	graph edgesToAll: aBlock
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> elementFor: aModel [

	^ nodeElements at: (graph nodeFor: aModel)
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> graph [
	"Answer the Laymina graph I fill; use it to tune layouts, padding or the router."

	^ graph
]

{ #category : 'initialization' }
LmBlocGraphBuilder >> initialize [

	super initialize.
	graph := LmGraph new.
	nodeElements := IdentityDictionary new.
	edgeElements := IdentityDictionary new.
	nodeShape := [ :model | self defaultNodeElementFor: model ].
	compoundShape := [ :model | self defaultCompoundElementFor: model ].
	edgeShape := [ :edge | self defaultEdgeElement ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> layout: aLayout [
	"Use aLayout for the top-level nodes, and for the children of nodes without their own layout."

	graph layout: aLayout
]

{ #category : 'private' }
LmBlocGraphBuilder >> measure: anElement [
	"Answer the extent anElement takes on its own. It is detached from any space, which is the case forceLayout is meant for: Bloc's measure: with an unspecified extent answers 0 @ 0 for an element sized with extent:."

	anElement forceLayout.
	^ anElement extent
]

{ #category : 'shapes' }
LmBlocGraphBuilder >> nodeElementLabeled: aString [
	"Answer the default leaf element, a light box, showing aString. Node shapes use me to show another label than the print string of their model."

	^ BlElement new
		  layout: BlFrameLayout new;
		  constraintsDo: [ :c |
			  c horizontal fitContent.
			  c vertical fitContent ];
		  padding: (BlInsets all: 4);
		  background: (Color r: 0.9 g: 0.93 b: 1.0);
		  border: (BlBorder paint: (Color r: 0.3 g: 0.4 b: 0.7) width: 1);
		  addChild: (BlTextElement new text: aString asRopedText);
		  yourself
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> nodeShape: aBlock [
	"aBlock answers the element of a leaf model; it is measured to give the extent of its node."

	nodeShape := aBlock
]

{ #category : 'building' }
LmBlocGraphBuilder >> nodes: aCollection [
	"Add a top-level leaf node for each model of aCollection."

	aCollection do: [ :each | graph addNode: each extent: 0 @ 0 ]
]

{ #category : 'building' }
LmBlocGraphBuilder >> nodes: aCollection children: aBlock [
	"Add a top-level node for each model of aCollection, and below it the nodes of the models aBlock answers, recursively."

	graph nodes: aCollection extent: [ :each | 0 @ 0 ] children: aBlock
]

{ #category : 'private' }
LmBlocGraphBuilder >> place: aNode [

	| element bounds |
	element := nodeElements at: aNode.
	bounds := result boundsOf: aNode.
	element position: bounds origin.
	aNode isLeaf ifFalse: [ element extent: bounds extent ]
]

{ #category : 'private' }
LmBlocGraphBuilder >> place: anEdgeElement along: aRoute [
	"Move anEdgeElement into the element of the container of aRoute and give it a polyline through the points of aRoute."

	| bounds parent |
	bounds := aRoute bounds.
	parent := aRoute container isGraph
		          ifTrue: [ container ]
		          ifFalse: [ nodeElements at: aRoute container ].
	anEdgeElement parent == parent ifFalse: [
		anEdgeElement removeFromParent.
		parent addChild: anEdgeElement ].
	anEdgeElement
		geometry: (BlPolylineGeometry vertices: (aRoute points collect: [ :each | each - bounds origin ]));
		position: bounds origin;
		extent: (bounds extent max: 1 @ 1)
]

{ #category : 'building' }
LmBlocGraphBuilder >> relayout [
	"Measure the leaf elements again, lay the graph out and move the elements. Nothing is animated; positions show after the next Bloc layout pass."

	graph nodes do: [ :each | each isLeaf ifTrue: [ each extent: (self measure: (nodeElements at: each)) ] ].
	result := graph computeLayout.
	container extent: result extent.
	graph nodes do: [ :each | self place: each ].
	graph edges do: [ :each | self place: (edgeElements at: each) along: (result routeOf: each) ]
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> result [
	"Answer the LmLayoutResult of the last build or relayout."

	^ result
]

{ #category : 'accessing' }
LmBlocGraphBuilder >> router: aRouter [

	graph router: aRouter
]
